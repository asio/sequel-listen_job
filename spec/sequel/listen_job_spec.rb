# frozen_string_literal: true

RSpec.describe Sequel::ListenJob do
  let(:db) do
    db = Sequel.mock(host: 'postgres')
    db.extend(described_class)
    def db.listen(*); end
    db
  end

  describe '#listen_job' do
    it 'raises ArgumentError when called without a block' do
      expect { db.listen_job('foo') }.to raise_error(ArgumentError, 'Block is required')
    end

    context 'when looping' do
      it 'fires the block with notification values via the :loop lambda' do
        allow(db).to receive(:listen) do |_channels, opts, &inner|
          inner.call('foo', 1, 'bar')
          opts[:loop].call(:conn)
        end

        yielded = []
        db.listen_job('foo', loop: true) { |c, p, pl| yielded << [c, p, pl] }

        expect(yielded).to eq([['foo', 1, 'bar']])
      end

      it 'fires the block with nils on timeout via the :loop lambda' do
        allow(db).to receive(:listen) do |_channels, opts, &_inner|
          opts[:loop].call(:conn)
        end

        yielded = []
        db.listen_job('foo', loop: true) { |c, p, pl| yielded << [c, p, pl] }

        expect(yielded).to eq([[nil, nil, nil]])
      end

      it 'distinguishes notifications from timeouts across iterations' do
        allow(db).to receive(:listen) do |_channels, opts, &inner|
          inner.call('foo', 1, 'bar')
          opts[:loop].call(:conn)
          opts[:loop].call(:conn)
        end

        yielded = []
        db.listen_job('foo', loop: true) { |c, p, pl| yielded << [c, p, pl] }

        expect(yielded).to eq([['foo', 1, 'bar'], [nil, nil, nil]])
      end

      it 'fires the warmup block via :after_listen when warmup is true' do
        allow(db).to receive(:listen) do |_channels, opts, &_inner|
          opts[:after_listen].call(:conn)
        end

        yielded = []
        db.listen_job('foo', loop: true, warmup: true) { |c, p, pl| yielded << [c, p, pl] }

        expect(yielded).to eq([[nil, nil, nil]])
      end

      it 'does not set :after_listen when warmup is false' do
        passed_opts = nil
        allow(db).to receive(:listen) { |_channels, opts, &_inner| passed_opts = opts }

        db.listen_job('foo', loop: true) { |*| nil }

        expect(passed_opts).not_to have_key(:after_listen)
      end
    end

    context 'without looping' do
      it 'fires the block once with notification values' do
        allow(db).to receive(:listen) do |_channels, _opts, &inner|
          inner.call('foo', 1, 'bar')
        end

        yielded = []
        db.listen_job('foo') { |c, p, pl| yielded << [c, p, pl] }

        expect(yielded).to eq([['foo', 1, 'bar']])
      end

      it 'fires the block once with nils on timeout' do
        allow(db).to receive(:listen)

        yielded = []
        db.listen_job('foo') { |c, p, pl| yielded << [c, p, pl] }

        expect(yielded).to eq([[nil, nil, nil]])
      end

      it 'ignores :warmup when :loop is false' do
        passed_opts = nil
        allow(db).to receive(:listen) { |_channels, opts, &_inner| passed_opts = opts }

        yielded = []
        db.listen_job('foo', warmup: true) { |c, p, pl| yielded << [c, p, pl] }

        expect(yielded.size).to eq(1)
        expect(passed_opts).not_to have_key(:after_listen)
      end
    end

    it 'returns the value of the last block invocation' do
      allow(db).to receive(:listen) do |_channels, opts, &inner|
        inner.call('foo', 1, 'bar')
        opts[:loop].call(:conn)
      end

      result = db.listen_job('foo', loop: true) { |_c, _p, _pl| :done }

      expect(result).to eq(:done)
    end
  end

  describe 'registration' do
    it 'registers itself as a Sequel database extension' do
      db = Sequel.mock(host: 'postgres')
      expect { db.extension(:listen_job) }.not_to raise_error
      expect(db).to respond_to(:listen_job)
    end
  end
end
