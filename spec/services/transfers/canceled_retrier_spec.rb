require 'rails_helper'

RSpec.describe Transfers::CanceledRetrier do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:cp) { create(:counterparty, account: account, creator: user) }
  let!(:xfer) do
    create :transfer,
           creator: user,
           account: account,
           to: account,
           from: cp,
           retry_on_cancel: true,
           status: 'canceled',
           cancelation_code: Transfer::NSF_FAILED_CODE
  end

  subject { described_class.new(transfer: xfer) }

  describe '#process' do
    it 'checks the ability of the transfer to retry' do
      expect(subject).to receive(:validate_retry_ability)
      subject.process
    end

    it 'halts execution if the retry ability has an error' do
      xfer.update(cancelation_code: 'unknown')
      expect { subject.process }.to_not change(Transfer, :count)
    end

    it 'halts execution if the transfer series has exhausted its retry count' do
      expect(subject).to receive(:should_retry?).and_return false
      expect { subject.process }.to_not change(Transfer, :count)
      expect(subject.errors).to be_present
    end

    it 'creates a new transfer mimicing the original but for the next business day' do
      d = Date.parse('2022-06-03')
      xfer.update(process_on: d)
      Timecop.freeze(d) do
        expect { subject.process }.to change(Transfer, :count).by(1)
      end

      new_attrs =
        subject.new_transfer.attributes.except(
          'created_at',
          'updated_at',
          'id',
          'processed_at',
          'status',
          'cancelation_code',
          'completion_estimate',
          'idempotency_key'
        )
      old_attrs =
        xfer.attributes.except(
          'created_at',
          'updated_at',
          'id',
          'processed_at',
          'status',
          'cancelation_code',
          'completion_estimate',
          'idempotency_key'
        )
      expected =
        old_attrs.merge(
          'process_on' => Date.parse('2022-06-06'),
          'retry_on_cancel' => true,
          'original_transfer_id' => xfer.id
        )
      expect(new_attrs).to eq expected
    end
  end

  describe '#validate_retry_ability' do
    it 'doesnt record errors if valid' do
      subject.validate_retry_ability
      expect(subject.errors).to be_empty
    end

    it 'records an error if its not a valid cancelation code for retry' do
      xfer.update(cancelation_code: 'unknown')
      subject.validate_retry_ability
      expect(subject.errors).to eq [
           'Transfer doesnt have a cancelation reason that can be retried'
         ]
    end

    it 'records an error if the parent wasnt flagged for retry' do
      xfer.update(retry_on_cancel: false)
      subject.validate_retry_ability
      expect(subject.errors).to eq [
           'Transfer must be flagged for retry to be retried.'
         ]
    end

    it 'records an error if the parent is for paysomeone' do
      xfer.update(context: 'paysomeone')
      subject.validate_retry_ability
      expect(subject.errors).to eq [
           'Cannot retry a transfer trying to paysomeone'
         ]
    end

    it 'records an error if the parent is a wire' do
      xfer.update(provider: 'wire')
      subject.validate_retry_ability
      expect(subject.errors).to eq [
           'Cannot retry a wire transfer',
           'Cannot retry an on-demand transfer. Handle the existing instead.'
         ]
    end

    it 'records an error if the parent is from on-demand' do
      xfer.update(service: 'on-demand')
      subject.validate_retry_ability
      expect(subject.errors).to eq [
           'Cannot retry an on-demand transfer. Handle the existing instead.'
         ]
    end
  end

  describe '#should_retry?' do
    it 'returns true if this is the first retry' do
      expect(subject.should_retry?).to eq true
    end

    it 'returns true if this is the second retry' do
      parent1 =
        create :transfer,
               creator: user,
               account: account,
               to: account,
               from: cp,
               retry_on_cancel: true,
               status: 'canceled',
               cancelation_code: Transfer::NSF_FAILED_CODE
      xfer.update(original_transfer: parent1)
      expect(subject.should_retry?).to eq true
    end

    it 'returns true if this is the third retry' do
      parent2 =
        create :transfer,
               creator: user,
               account: account,
               to: account,
               from: cp,
               retry_on_cancel: true,
               status: 'canceled',
               cancelation_code: Transfer::NSF_FAILED_CODE
      parent1 =
        create :transfer,
               creator: user,
               account: account,
               to: account,
               from: cp,
               retry_on_cancel: true,
               status: 'canceled',
               cancelation_code: Transfer::NSF_FAILED_CODE,
               original_transfer: parent2
      xfer.update(original_transfer: parent1)
      expect(subject.should_retry?).to eq true
    end

    it 'returns false if this is the fourth retry' do
      parent3 =
        create :transfer,
               creator: user,
               account: account,
               to: account,
               from: cp,
               retry_on_cancel: true,
               status: 'canceled',
               cancelation_code: Transfer::NSF_FAILED_CODE
      parent2 =
        create :transfer,
               creator: user,
               account: account,
               to: account,
               from: cp,
               retry_on_cancel: true,
               status: 'canceled',
               cancelation_code: Transfer::NSF_FAILED_CODE,
               original_transfer: parent3
      parent1 =
        create :transfer,
               creator: user,
               account: account,
               to: account,
               from: cp,
               retry_on_cancel: true,
               status: 'canceled',
               cancelation_code: Transfer::NSF_FAILED_CODE,
               original_transfer: parent2
      xfer.update(original_transfer: parent1)
      expect(subject.should_retry?).to eq false
    end
  end
end
