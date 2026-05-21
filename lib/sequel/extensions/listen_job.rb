# frozen_string_literal: true

require 'sequel'
require_relative '../listen_job/version'

module Sequel
  # Sequel extension that adds +listen_job+ for processing PostgreSQL
  # LISTEN/NOTIFY notifications in a structured loop.
  #
  # Built on Sequel's native +:loop+ and +:after_listen+ hooks: a single
  # +LISTEN+ stays open across iterations, and the supplied block fires on
  # every notification, every timeout, and (optionally) once at startup.
  #
  # Activate on a database with:
  #   DB.extension :listen_job
  #
  # @example
  #   DB.listen_job(:orders, timeout: 10, loop: true, warmup: true) do |channel, pid, payload|
  #     if channel.nil?
  #       logger.debug('warmup or 10s timeout')
  #     else
  #       process(payload)
  #     end
  #   end
  module ListenJob
    # Listens for PostgreSQL notifications on one or more channels and yields
    # to the block for each notification, each timeout, and (optionally) once
    # at startup before any waiting.
    #
    # @param channels [Symbol, String, Array<Symbol, String>] One or more
    #   channel names to LISTEN on.
    # @param timeout [Numeric] Seconds to wait for a notification.
    # @param loop [Boolean] Keep processing after the first iteration.
    # @param warmup [Boolean] When paired with +loop: true+, invoke the
    #   block once with +(nil, nil, nil)+ immediately after +LISTEN+ is
    #   sent, before any waiting. Ignored when +loop+ is false.
    # @yield [channel, pid, payload]
    # @yieldparam channel [String, nil] Channel name, or +nil+ on timeout
    #   or warmup.
    # @yieldparam pid [Integer, nil] PID of the notifying backend, or +nil+.
    # @yieldparam payload [String, nil] Notification payload, or +nil+.
    # @return [Object] The return value of the last block invocation.
    # @raise [ArgumentError] If called without a block.
    def listen_job(channels, timeout: 5, loop: false, warmup: false)
      raise ArgumentError, 'Block is required' unless block_given?

      channels    = Array(channels)
      listen_opts = { timeout: }
      result = captured = nil

      if loop
        listen_opts[:after_listen] = ->(_conn) { result = yield(nil, nil, nil) } if warmup
        listen_opts[:loop] = lambda do |_conn|
          result = yield(*(captured || [nil, nil, nil]))
          captured = nil
        end
        listen(channels, listen_opts) { |c, p, pl| captured = [c, p, pl] }
      else
        listen(channels, listen_opts) { |c, p, pl| captured = [c, p, pl] }
        result = yield(*(captured || [nil, nil, nil]))
      end

      result
    end
  end

  Database.register_extension(:listen_job, ListenJob)
end
