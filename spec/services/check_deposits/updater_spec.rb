require 'rails_helper'

RSpec.describe CheckDeposits::Updater do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:rel) do
    Relationship.create_couple(user: user, partner: account.users.last)
  end

  let(:args) do
    {
      front_image_file_name: 'front.jpg',
      back_image_file_name: 'back.jpg',
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      memo: 'This is for a test',
      os_name: 'ios',
      os_version: '14',
      submitted_at: Time.now.utc,
      back_tp_file_id: 'file1',
      front_tp_file_id: 'file2',
      tp_status: 'submitted',
      tp_id: 'abc123'
    }
  end
  let(:deposit) { CheckDeposit.create(args) }
  let(:subject) { described_class.new(check_deposit: deposit) }

  describe '#new' do
    it 'requires the deposit' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#tp_data' do
    it 'queries TP for its response' do
      query = Treasury::CheckDeposit.new
      expect(query).to receive(:retrieve).with(
        id: 'abc123'
      ).and_return OpenStruct.new(
                                                        data: {
                                                          'status' => 'sent',
                                                          'amount' => '100.10',
                                                          'error' => 'no error'
                                                        }
                                                      )
      expect(Treasury::CheckDeposit).to receive(:new).and_return query
      expect(subject.tp_data).to eq(
        { 'status' => 'sent', 'amount' => '100.10', 'error' => 'no error' }
      )
    end
  end

  describe '#process' do
    it 'updates the deposit with the updated data' do
      allow_any_instance_of(Treasury::CheckDeposit).to receive(
        :retrieve
      ).and_return OpenStruct.new(
                                      data: {
                                        'status' => 'sent',
                                        'amount' => '100.10',
                                        'error' => 'no error'
                                      }
                                    )
      subject.process
      expect(deposit.reload.tp_status).to eq 'sent'
      expect(deposit.amount_in_cents).to eq 10_010
      expect(deposit.tp_error).to eq 'no error'
    end

    it 'creates an activity event if the status moved to error' do
      allow_any_instance_of(Treasury::CheckDeposit).to receive(
        :retrieve
      ).and_return OpenStruct.new(
                                      data: {
                                        'status' => 'error',
                                        'amount' => '100.10',
                                        'error' => ''
                                      }
                                    )
      expect { subject.process }.to change(ActivityEvent, :count).by(2)
      expect(
        ActivityEvent.where(event: Activity::CheckDeposits::DepositError::EVENT)
          .pluck(:user_id)
      ).to contain_exactly(user.id)
      expect(
        ActivityEvent.where(
          event: Activity::CheckDeposits::PartnerDepositError::EVENT
        ).pluck(:user_id)
      ).to contain_exactly(user.partner.id)
    end

    it 'doesnt create an activity event if the status moved to error but should not notify' do
      deposit.update(no_error_notify: true)
      allow_any_instance_of(Treasury::CheckDeposit).to receive(
        :retrieve
      ).and_return OpenStruct.new(
                                      data: {
                                        'status' => 'error',
                                        'amount' => '100.10',
                                        'error' => ''
                                      }
                                    )
      expect { subject.process }.to_not change(ActivityEvent, :count)
    end

    it 'doesnt create an activity event if the status already was error' do
      deposit.update(tp_status: 'error')
      allow_any_instance_of(Treasury::CheckDeposit).to receive(
        :retrieve
      ).and_return OpenStruct.new(
                                      data: {
                                        'status' => 'error',
                                        'amount' => '100.10',
                                        'error' => ''
                                      }
                                    )
      expect(ActivityEvent).to_not receive(:create)
      subject.process
    end

    it 'creates an activity event if the status moved to returned' do
      allow_any_instance_of(Treasury::CheckDeposit).to receive(
        :retrieve
      ).and_return OpenStruct.new(
                                      data: {
                                        'status' => 'returned',
                                        'amount' => '100.10',
                                        'error' => ''
                                      }
                                    )
      expect { subject.process }.to change(ActivityEvent, :count).by(2)
      expect(
        ActivityEvent.where(
          event: Activity::CheckDeposits::ReturnedError::EVENT
        ).pluck(:user_id)
      ).to contain_exactly(user.id)

      expect(
        ActivityEvent.where(
          event: Activity::CheckDeposits::PartnerDepositReturned::EVENT
        ).pluck(:user_id)
      ).to contain_exactly(user.partner.id)
    end

    it 'doesnt create an activity event if the status already was returned' do
      deposit.update(tp_status: 'returned')
      allow_any_instance_of(Treasury::CheckDeposit).to receive(
        :retrieve
      ).and_return OpenStruct.new(
                                      data: {
                                        'status' => 'returned',
                                        'amount' => '100.10',
                                        'error' => ''
                                      }
                                    )
      expect(ActivityEvent).to_not receive(:create)
      subject.process
    end
  end
end
