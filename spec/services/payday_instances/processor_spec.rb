require 'rails_helper'

RSpec.describe PaydayInstances::Processor do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:personal_account) { create :account, owners: [user] }
  let(:paycheck) { create(:paycheck, account: account) }
  let(:cp) { create(:counterparty, :ach, creator: user) }
  let(:goal) { create(:goal, account: account) }
  let(:disbursements) do
    [
      { to_id: cp.id, to_type: 'Counterparty', amount_in_cents: 100_00 },
      { to_id: goal.id, to_type: 'Goal', amount_in_cents: 12_00 }
    ]
  end
  let!(:paycheck_rule) do
    create(:paycheck_rule, paycheck: paycheck, disbursements: disbursements)
      .tap { |pr| pr.payday_instances.destroy_all }
  end
  let!(:payday_instance) do
    create(
      :payday_instance,
      paycheck_rule: paycheck_rule,
      process_on: paycheck.next_predicted_date
    )
  end

  subject { described_class.new(payday_instance: payday_instance) }

  describe '#capture_disbursements' do
    it 'stores disbursements on the instance if not set' do
      expect(payday_instance.disbursements.empty?).to eq true
      expect { subject.capture_disbursements }.to change(
          payday_instance,
          :disbursements
        )
        .from([])
        .to(disbursements.map(&:stringify_keys))
    end

    it 'doesnt modify disbursements if already set' do
      payday_instance.update(disbursements: [{ to_id: 1, to_type: 'Goal' }])
      expect do
        subject.capture_disbursements.to_not(
          change(payday_instance, :disbursements)
        )
      end
    end
  end

  describe '#validate' do
    it 'records an error if payday instance is sent' do
      payday_instance.update(status: 'sent')
      expect { subject.validate }.to change(subject, :errors).to(
        [{ status: 'Payday is not pending processing' }]
      )
    end

    it 'records an error if payday instance has a processed timestamp' do
      payday_instance.update(processed_at: Time.current)
      expect { subject.validate }.to change(subject, :errors).to(
        [{ processed_at: 'Payday has already been processed' }]
      )
    end

    it 'records an error if paycheck rule is deleted' do
      paycheck_rule.update(deleted_at: Time.current)
      expect { subject.validate }.to change(subject, :errors).to(
        [{ paycheck_rule: 'Paycheck rule has been deleted' }]
      )
    end

    it 'records an error if paycheck rule is deactivated' do
      paycheck.update(activated_at: nil)
      expect { subject.validate }.to change(subject, :errors).to(
        [{ paycheck: 'Paycheck is not active' }]
      )
    end
  end

  describe '#process' do
    it 'doesnt process if there are errors' do
      payday_instance.update(status: 'sent')
      expect { subject.process }.to_not change(Transfer, :count)
    end

    context 'when the disbursement has internal subaccounts' do
      let(:g2) { create(:goal, account: account) }
      let(:disbursements) do
        [
          { to_id: goal.id, to_type: 'Goal', amount_in_cents: 12_00 },
          { to_id: g2.id, to_type: 'Goal', amount_in_cents: 10_50 }
        ]
      end

      before do
        allow_any_instance_of(Account).to receive(:raw_balance_data).and_return(
          OpenStruct.new(available_balance: 200_00, current_balance: 200_00)
        )
      end

      it 'notifies the user when processed' do
        expect { subject.process }.to change {
          ActivityEvent.where(
            event: Activity::AutomationPlus::PaydaySucceeded::EVENT,
            user: account.users
          ).count
        }.by(2)
      end

      it 'automates an internal book transfer' do
        expect { subject.process }.to change(Transfer, :count).by(1)
        xfer = subject.transfers.first
        expect(xfer).to have_attributes(
          from: account,
          to: account,
          amount_in_cents: 2250,
          process_on: Date.today,
          creator: user,
          source: payday_instance,
          service: 'on-demand',
          limit_type: 'zeta_book'
        )
        expect(xfer.persisted?).to eq true
        expect(xfer.processed_at).to_not eq nil
        expect(xfer.status).to eq 'sent'
        expect(xfer.trans).to_not be_empty
        expect(subject.payday_instance.processed_at).to_not eq nil
        expect(subject.payday_instance.status).to eq 'sent'
        expect(subject.payday_instance.results).to_not eq({})
      end

      it 'stores results correctly' do
        subject.process
        expect(payday_instance.reload.results).to eq(
          [
            {
              to_id: goal.id,
              to_type: 'Goal',
              amount_in_cents: 12_00,
              transfer_id: subject.transfers.first.id,
              error_message: nil
            },
            {
              to_id: g2.id,
              to_type: 'Goal',
              amount_in_cents: 10_50,
              transfer_id: subject.transfers.first.id,
              error_message: nil
            }
          ].map(&:stringify_keys)
        )
      end
    end

    context 'when the disbursement has external accounts' do
      let(:disbursements) do
        [
          {
            to_id: personal_account.id,
            to_type: 'Account',
            amount_in_cents: 12_00
          }
        ]
      end

      before do
        allow_any_instance_of(Account).to receive(:raw_balance_data).and_return(
          OpenStruct.new(available_balance: 200_00, current_balance: 200_00)
        )
      end

      it 'enqueues an external book transfer' do
        expect(Transfers::SubmittalJob).to receive(:perform_later)
        expect { subject.process }.to change(Transfer, :count).by(1)
        xfer = subject.transfers.first
        expect(xfer).to have_attributes(
          from: account,
          to: personal_account,
          amount_in_cents: 12_00,
          process_on: Date.today,
          creator: user,
          source: payday_instance,
          service: 'on-demand',
          limit_type: 'book'
        )
        expect(xfer.persisted?).to eq true
        expect(subject.payday_instance.processed_at).to_not eq nil
        expect(subject.payday_instance.status).to eq 'sent'
        expect(subject.payday_instance.results).to_not eq({})
      end

      it 'stores results correctly' do
        subject.process
        expect(payday_instance.reload.results).to eq(
          [
            {
              to_id: personal_account.id,
              to_type: 'Account',
              amount_in_cents: 12_00,
              transfer_id: subject.transfers.first.id,
              error_message: nil
            }
          ].map(&:stringify_keys)
        )
      end
    end

    context 'when the disbursement has ACH counterparties' do
      let(:disbursements) do
        [{ to_id: cp.id, to_type: 'Counterparty', amount_in_cents: 12_00 }]
      end

      before do
        allow_any_instance_of(Account).to receive(:raw_balance_data).and_return(
          OpenStruct.new(available_balance: 200_00, current_balance: 200_00)
        )
      end

      it 'enqueues an automation ach transfer' do
        expect(Transfers::SubmittalJob).to receive(:perform_later)
        expect { subject.process }.to change(Transfer, :count).by(1)
        xfer = subject.transfers.first
        expect(xfer).to have_attributes(
          from: account,
          to: cp,
          amount_in_cents: 12_00,
          process_on: Date.today,
          creator: user,
          source: payday_instance,
          service: 'on-demand',
          limit_type: 'automation_ach_credit'
        )
        expect(xfer.persisted?).to eq true
        expect(subject.payday_instance.processed_at).to_not eq nil
        expect(subject.payday_instance.status).to eq 'sent'
        expect(subject.payday_instance.results).to_not eq({})
      end

      it 'stores results correctly' do
        subject.process
        expect(payday_instance.reload.results).to eq(
          [
            {
              to_id: cp.id,
              to_type: 'Counterparty',
              amount_in_cents: 12_00,
              transfer_id: subject.transfers.first.id,
              error_message: nil
            }
          ].map(&:stringify_keys)
        )
      end
    end
  end

  describe '#internal_book_disbursements' do
    before { subject.capture_disbursements }

    it 'returns the expected data set when all valid' do
      expect(subject.internal_book_disbursements).to eq(
        [
          {
            to_id: goal.id,
            to_type: 'Goal',
            amount_in_cents: 12_00
          }.stringify_keys
        ]
      )
    end

    it 'filters and records an error when the subaccount doesnt belong' do
      g2 = create(:goal, account: personal_account)
      subject.payday_instance.update(
        disbursements: [
          { to_id: cp.id, to_type: 'Counterparty', amount_in_cents: 100_00 },
          { to_id: goal.id, to_type: 'Goal', amount_in_cents: 12_00 },
          { to_id: g2.id, to_type: 'Goal', amount_in_cents: 15_00 }
        ]
      )
      expect(subject.internal_book_disbursements).to eq(
        [
          {
            to_id: goal.id,
            to_type: 'Goal',
            amount_in_cents: 12_00
          }.stringify_keys
        ]
      )
    end
  end

  describe '#external_book_disbursements' do
    let(:disbursements) do
      [
        { to_id: cp.id, to_type: 'Counterparty', amount_in_cents: 100_00 },
        { to_id: goal.id, to_type: 'Goal', amount_in_cents: 12_00 },
        {
          to_id: personal_account.id,
          to_type: 'Account',
          amount_in_cents: 12_00
        }
      ]
    end
    before { subject.capture_disbursements }

    it 'returns the expected data set when all valid' do
      expect(subject.external_book_disbursements).to eq(
        [
          {
            to_id: personal_account.id,
            to_type: 'Account',
            amount_in_cents: 12_00
          }.stringify_keys
        ]
      )
    end

    it 'filters and records an error when the subaccount doesnt belong' do
      account3 = create(:account)
      subject.payday_instance.update(
        disbursements: [
          { to_id: cp.id, to_type: 'Counterparty', amount_in_cents: 100_00 },
          { to_id: goal.id, to_type: 'Goal', amount_in_cents: 12_00 },
          {
            to_id: personal_account.id,
            to_type: 'Account',
            amount_in_cents: 12_00
          },
          { to_id: account3.id, to_type: 'Account', amount_in_cents: 18_00 }
        ]
      )
      expect(subject.external_book_disbursements).to eq(
        [
          {
            to_id: personal_account.id,
            to_type: 'Account',
            amount_in_cents: 12_00
          }.stringify_keys
        ]
      )
    end
  end

  describe '#ach_disbursements' do
    before { subject.capture_disbursements }

    it 'returns the expected data set when all valid' do
      expect(subject.ach_disbursements).to eq(
        [
          {
            to_id: cp.id,
            to_type: 'Counterparty',
            amount_in_cents: 100_00
          }.stringify_keys
        ]
      )
    end

    it 'filters and records an error when the subaccount doesnt belong' do
      cp2 = create(:counterparty, creator: create(:user))
      subject.payday_instance.update(
        disbursements: [
          { to_id: cp.id, to_type: 'Counterparty', amount_in_cents: 100_00 },
          { to_id: cp2.id, to_type: 'Counterparty', amount_in_cents: 100_00 },
          { to_id: goal.id, to_type: 'Goal', amount_in_cents: 12_00 }
        ]
      )
      expect(subject.ach_disbursements).to eq(
        [
          {
            to_id: cp.id,
            to_type: 'Counterparty',
            amount_in_cents: 100_00
          }.stringify_keys
        ]
      )
    end
  end
end
