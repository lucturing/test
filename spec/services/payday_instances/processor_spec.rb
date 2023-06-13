require 'rails_helper'

RSpec.describe PaydayInstances::Processor do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:personal_account) { create :account, owners: [user] }
  let(:paycheck) { create(:paycheck, account: account) }
  let(:cp) { create(:counterparty, :ach, creator: user) }
  let(:goal) { create(:goal, account: account) }
  let!(:paycheck_rule) do
    pr =
      create(:paycheck_rule, paycheck: paycheck).tap do |pr|
        pr.payday_instances.destroy_all
      end
    pr.automation_disbursements.create(target: cp, amount_in_cents: 100_00)
    pr.automation_disbursements.create(target: goal, amount_in_cents: 12_00)
    pr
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
      expect(payday_instance.automation_disbursements.empty?).to eq true
      expect { subject.capture_disbursements }.to change(
        AutomationDisbursement,
        :count
      ).by(2)
      expect(
        payday_instance.automation_disbursements.map { |d|
          [d.target, d.amount_in_cents]
        }
      ).to match_array([[cp, 100_00], [goal, 12_00]])
    end

    it 'doesnt modify disbursements if already set' do
      payday_instance.automation_disbursements.create(
        target: cp,
        amount_in_cents: 500_00
      )
      expect do
        subject.capture_disbursements.to_not(
          change(payday_instance, :automation_disbursements)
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
      subject.paycheck.update(activated_at: nil)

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

      before do
        account.update(available_balance: 200_00, current_balance: 200_00)
        paycheck_rule.automation_disbursements.destroy_all
        paycheck_rule.automation_disbursements.create(
          target: goal,
          amount_in_cents: 12_00
        )
        paycheck_rule.automation_disbursements.create(
          target: g2,
          amount_in_cents: 10_50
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
        expect(
          payday_instance.reload.automation_disbursements.find_by(target: goal)
        ).to have_attributes(
          amount_in_cents: 12_00,
          transfer_id: subject.transfers.first.id,
          error_message: nil
        )
        expect(
          payday_instance.automation_disbursements.find_by(target: g2)
        ).to have_attributes(
          amount_in_cents: 10_50,
          transfer_id: subject.transfers.first.id,
          error_message: nil
        )
      end
    end

    context 'when the disbursement has external accounts' do
      before do
        account.update(available_balance: 200_00, current_balance: 200_00)
        paycheck_rule.automation_disbursements.destroy_all
        paycheck_rule.automation_disbursements.create(
          target: personal_account,
          amount_in_cents: 12_00
        )
      end

      it 'enqueues an external book transfer and stores results' do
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
        expect(
          subject.payday_instance.automation_disbursements.find_by(
            target: personal_account
          )
        ).to have_attributes(
          transfer_id: xfer.id,
          error_message: nil,
          amount_in_cents: 12_00
        )
      end
    end

    context 'when the disbursement has ACH counterparties' do
      before do
        account.update(available_balance: 200_00, current_balance: 200_00)
        paycheck_rule.automation_disbursements.destroy_all
        paycheck_rule.automation_disbursements.create(
          target: cp,
          amount_in_cents: 12_00
        )
      end

      it 'enqueues an automation ach transfer and stores results' do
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
        expect(
          subject.payday_instance.automation_disbursements.find_by(target: cp)
        ).to have_attributes(
          transfer_id: xfer.id,
          error_message: nil,
          amount_in_cents: 12_00
        )
      end
    end
  end

  describe '#internal_book_disbursements' do
    before { subject.capture_disbursements }

    it 'returns the expected data set when all valid' do
      expect(subject.internal_book_disbursements.map(&:target_type)).to eq(
        ['Goal']
      )
    end
  end

  describe '#external_book_disbursements' do
    before do
      paycheck_rule.automation_disbursements.destroy_all
      paycheck_rule.automation_disbursements.create(
        target: cp,
        amount_in_cents: 100_00
      )
      paycheck_rule.automation_disbursements.create(
        target: personal_account,
        amount_in_cents: 12_00
      )
      paycheck_rule.automation_disbursements.create(
        target: goal,
        amount_in_cents: 12_00
      )
      subject.capture_disbursements
    end

    it 'returns the expected data set when all valid' do
      expect(subject.external_book_disbursements.map(&:target_type)).to eq(
        ['Account']
      )
    end
  end

  describe '#ach_disbursements' do
    before { subject.capture_disbursements }

    it 'returns the expected data set when all valid' do
      expect(subject.ach_disbursements.map(&:target_type)).to eq(
        ['Counterparty']
      )
    end
  end
end
