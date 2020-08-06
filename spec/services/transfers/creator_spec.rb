require 'rails_helper'

RSpec.describe Transfers::Creator do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:to) { create(:goal, user_ids: account.user_ids, creator: user) }

  let(:data) do
    {
      from_id: account.id,
      from_type: account.class.to_s,
      to_id: to.id,
      to_type: to.class.to_s,
      service: 'standard',
      amount_in_cents: 10_000,
      process_at: Transfers::Processor.next_standard_time.iso8601
    }
  end
  let(:subject) { described_class.new(user: user, data: data) }

  describe '#new' do
    it 'expects arguments for user and data' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { described_class.new(user: user) }.to raise_error ArgumentError
      expect { described_class.new(user: user, data: {}) }.to_not raise_error
    end

    it 'creates an empty array for errors' do
      expect(subject.errors).to eq []
    end

    it 'instantiates a new transfer object with expected attributes' do
      t = subject.transfer
      expect(t).to be_a Transfer
      expect(t.process_at).to eq DateTime.parse(data[:process_at])
      expect(t.from).to eq account
      expect(t.to).to eq to
      expect(t.amount_in_cents).to eq 10_000
      expect(t.service).to eq 'standard'
      expect(t.creator).to eq user
      expect(t.status).to eq 'hold'
    end

    it 'records an error if the process_at datetime isnt valid' do
      data[:process_at] = nil
      expect { subject }.to_not raise_error
      expect(subject.errors).to eq [
           { field: 'process_at', error: 'must be a valid ISO8601 format' }
         ]
    end
  end

  describe '#format_date' do
    it 'returns a datetime object from the provided string at the right hour for processing' do
      Timecop.freeze(Time.parse('2020-07-08')) do
        expect(subject.format_date(Time.now.utc.iso8601)).to eq Time.parse(
             '2020-07-08 10:45:00 PST'
           )
      end
    end

    it 'rescues the error but records it if its an invalid date' do
      subject.format_date(nil)
      expect(subject.errors).to eq [
           { field: 'process_at', error: 'must be a valid ISO8601 format' }
         ]
    end
  end

  describe '#create' do
    it 'validates the necessary things' do
      expect(subject).to receive(:validate_from)
      expect(subject).to receive(:validate_to)
      expect(subject).to receive(:validate_process_at)
      expect(subject).to receive(:validate_amount)
      subject.create
    end

    it 'persists the transfer if there are no errors' do
      subject.create
      expect(subject.transfer.persisted?).to eq true
    end

    it 'appends model errors to the errors object' do
      subject.transfer.creator = nil
      subject.create
      expect(subject.errors).to eq [
           { field: 'creator_id', error: "can't be blank" },
           { field: 'creator_type', error: "can't be blank" }
         ]
    end

    context 'book transfers with process now set' do
      let(:data) do
        {
          from_id: account.id,
          from_type: account.class.to_s,
          to_id: to.id,
          to_type: to.class.to_s,
          service: 'standard',
          amount_in_cents: 10_000,
          process_at: Transfers::Processor.next_standard_time.iso8601,
          process_now: true
        }
      end

      it 'processes the transfer' do
        pr = Transfers::Processor.new(transfer: Transfer.new)
        expect(pr).to receive(:process)
        expect(Transfers::Processor).to receive(:new).and_return pr
        expect(subject.create.persisted?).to eq true
      end
    end

    context 'book transfers without process now set' do
      let(:data) do
        {
          from_id: account.id,
          from_type: account.class.to_s,
          to_id: to.id,
          to_type: to.class.to_s,
          service: 'standard',
          amount_in_cents: 10_000,
          process_at: Transfers::Processor.next_standard_time.iso8601,
          process_now: false
        }
      end

      it 'processes the transfer' do
        expect(Transfers::Processor).to_not receive(:new)
        expect(subject.create.persisted?).to eq true
      end
    end

    context 'external transfers with process now set' do
      let(:counterparty) { create(:counterparty, creator: user) }
      let(:data) do
        {
          from_id: account.id,
          from_type: account.class.to_s,
          to_type: counterparty.class.to_s,
          to_id: counterparty.id,
          service: 'standard',
          amount_in_cents: 10_000,
          process_at: Transfers::Processor.next_standard_time.iso8601,
          process_now: true
        }
      end

      before do
        AccessibleCounterparty.create(
          user: user, counterparty: counterparty, added_by_id: user.id
        )
      end

      it 'doesnt immediately process the transfer' do
        expect(Transfers::Processor).to_not receive(:new)
        expect(subject.create.persisted?).to eq true
      end
    end
  end
end
