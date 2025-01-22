require 'rails_helper'

RSpec.describe AutomationInstances::Processor do
  let_it_be(:account, reload: true) do
    create(
      :account,
      :with_limits,
      available_balance: 10_00,
      current_balance: 10_00
    )
  end
  let_it_be(:user) { account.users.first }
  let_it_be(:personal_account) { create :account, owners: [user] }
  let_it_be(:automation, reload: true) { create(:automation, account:) }
  let_it_be(:cp) { create(:counterparty, :ach, creator: user) }
  let_it_be(:goal) { create(:goal, account:) }
  let_it_be(:automation_rule) do
    pr =
      create(:automation_rule, automation:).tap do |pr|
        pr.automation_instances.destroy_all
      end
    pr.automation_disbursements.create(target: cp, amount_in_cents: 100_00)
    pr.automation_disbursements.create(target: goal, amount_in_cents: 12_00)
    pr.automation_disbursements.create(
      target: personal_account,
      amount_in_cents: 12_00,
      transfer_context: 'zeta_pay'
    )
    pr
  end
  let_it_be(:automation_instance) do
    create(
      :automation_instance,
      automation_rule:,
      process_on: automation.next_predicted_date
    )
  end

  subject { described_class.new(automation_instance:) }

  describe '#capture_disbursements' do
    it 'stores disbursements on the instance if not set' do
      expect(automation_instance.automation_disbursements.empty?).to eq true
      expect { subject.capture_disbursements }.to change(
        AutomationDisbursement,
        :count
      ).by(3)
      expect(
        automation_instance.automation_disbursements.map do |d|
          [d.target, d.amount_in_cents]
        end
      ).to match_array([[cp, 100_00], [goal, 12_00], [personal_account, 12_00]])
    end

    it 'doesnt modify disbursements if already set' do
      automation_instance.automation_disbursements.create(
        target: cp,
        amount_in_cents: 500_00
      )
      expect do
        subject.capture_disbursements.to_not(
          change(automation_instance, :automation_disbursements)
        )
      end
    end
  end

  describe '#validate' do
    it 'records an error if automation instance is sent' do
      automation_instance.update(status: 'sent')
      expect { subject.validate }.to change(subject, :errors).to(
        [{ status: 'Automation is not pending processing' }]
      )
    end

    it 'records an error if automation instance has a processed timestamp' do
      automation_instance.update(processed_at: Time.current)
      expect { subject.validate }.to change(subject, :errors).to(
        [{ processed_at: 'Automation has already been processed' }]
      )
    end

    it 'records an error if automation rule is deleted' do
      automation_rule.update(deleted_at: Time.current)
      expect { subject.validate }.to change(subject, :errors).to(
        [{ automation_rule: 'Automation rule has been deleted' }]
      )
    end

    it 'records an error if automation rule is deactivated' do
      subject.automation.update(activated_at: nil)

      expect { subject.validate }.to change(subject, :errors).to(
        [{ automation: 'Automation is not active' }]
      )
    end
  end

  describe '#process' do
    it 'doesnt process if there are errors' do
      automation_instance.update(status: 'sent')
      expect { subject.process }.to_not change(Transfer, :count)
    end

    context 'when the disbursement has internal subaccounts' do
      let_it_be(:g2) { create(:goal, account:) }
      let_it_be(:disbursement) do
        automation_rule.automation_disbursements.create(
          target: g2,
          amount_in_cents: 10_50
        )
      end

      before do
        account.update(available_balance: 200_00, current_balance: 200_00)
        automation_rule
          .automation_disbursements
          .where.not(target_type: Goal.name)
          .destroy_all
      end

      it 'notifies the user when processed' do
        expect { subject.process }.to change {
          ActivityEvent.where(
            event: Activity::AutomationPlus::AutomationSucceeded::EVENT,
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
          source: automation_instance,
          service: 'on-demand',
          limit_type: 'zeta_book'
        )
        expect(xfer.persisted?).to eq true
        expect(xfer.processed_at).to_not eq nil
        expect(xfer.status).to eq 'sent'
        expect(xfer.trans).to_not be_empty
        expect(subject.automation_instance.processed_at).to_not eq nil
        expect(subject.automation_instance.status).to eq 'sent'
        expect(subject.automation_instance.results).to_not eq({})
      end

      it 'stores results correctly' do
        subject.process
        expect(
          automation_instance.reload.automation_disbursements.find_by(
            target: goal
          )
        ).to have_attributes(
          amount_in_cents: 12_00,
          transfer_id: subject.transfers.first.id,
          error_message: nil
        )
        expect(
          automation_instance.automation_disbursements.find_by(target: g2)
        ).to have_attributes(
          amount_in_cents: 10_50,
          transfer_id: subject.transfers.first.id,
          error_message: nil
        )
      end

      context 'the internal book transfer fails unexpectedly' do
        before do
          account.update(available_balance: 0, current_balance: 0)
          automation_instance.update(tran: create(:tran, amount_in_cents: 100))
        end

        it 'stores results correctly' do
          subject.process
          xfer = subject.transfers.first
          expect(
            automation_instance.reload.automation_disbursements.find_by(
              target: goal
            )
          ).to have_attributes(
            amount_in_cents: 12_00,
            transfer_id: xfer.id,
            error_message: 'insufficient funds'
          )
          expect(
            automation_instance.automation_disbursements.find_by(target: g2)
          ).to have_attributes(
            amount_in_cents: 10_50,
            transfer_id: xfer.id,
            error_message: 'insufficient funds'
          )
        end
      end
    end

    context 'when the disbursement has external accounts' do
      before do
        account.update(available_balance: 200_00, current_balance: 200_00)
        automation_rule
          .automation_disbursements
          .where.not(target_type: 'Account')
          .destroy_all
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
          source: automation_instance,
          service: 'on-demand',
          limit_type: 'book',
          context: 'zeta_pay'
        )
        expect(xfer.persisted?).to eq true
        expect(subject.automation_instance.processed_at).to_not eq nil
        expect(subject.automation_instance.status).to eq 'sent'
        expect(
          subject.automation_instance.automation_disbursements.find_by(
            target: personal_account
          )
        ).to have_attributes(
          transfer_id: xfer.id,
          error_message: nil,
          amount_in_cents: 12_00
        )
      end

      context 'disbursement is not zeta_pay' do
        before do
          automation_rule
            .automation_disbursements
            .where(target: personal_account)
            .update_all(transfer_context: 'transfer')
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
            source: automation_instance,
            service: 'on-demand',
            limit_type: 'book',
            context: 'transfer'
          )
          expect(xfer.persisted?).to eq true
          expect(subject.automation_instance.processed_at).to_not eq nil
          expect(subject.automation_instance.status).to eq 'sent'
          expect(
            subject.automation_instance.automation_disbursements.find_by(
              target: personal_account
            )
          ).to have_attributes(
            transfer_id: xfer.id,
            error_message: nil,
            amount_in_cents: 12_00
          )
        end
      end
    end

    context 'when the disbursement has ACH counterparties' do
      before do
        account.update(available_balance: 200_00, current_balance: 200_00)
        automation_rule
          .automation_disbursements
          .where.not(target_type: Counterparty.name)
          .destroy_all
      end

      it 'enqueues an automation ach transfer and stores results' do
        expect(Transfers::SubmittalJob).to receive(:perform_later)
        expect { subject.process }.to change(Transfer, :count).by(1)
        xfer = subject.transfers.first
        expect(xfer).to have_attributes(
          from: account,
          to: cp,
          amount_in_cents: 100_00,
          process_on: Date.today,
          creator: user,
          source: automation_instance,
          service: 'on-demand',
          limit_type: 'automation_ach_credit'
        )
        expect(xfer.persisted?).to eq true
        expect(subject.automation_instance.processed_at).to_not eq nil
        expect(subject.automation_instance.status).to eq 'sent'
        expect(
          subject.automation_instance.automation_disbursements.find_by(
            target: cp
          )
        ).to have_attributes(
          transfer_id: xfer.id,
          error_message: nil,
          amount_in_cents: 100_00
        )
      end
    end

    context 'when fallback to ATS occurs' do
      before do
        account.update(available_balance: 200_000, current_balance: 200_000)
        automation.update(fallback_to_ats: true)
        automation_instance.update(
          tran: create(:tran, amount_in_cents: 100_00)
        )
      end

      it 'records those results as well' do
        expect do
          subject.process
        end.to(
          change do
            automation_instance.values_at(
              :fallback_used,
              :fallback_amount_in_cents
            )
          end.from([false, nil]).to([true, 24_00])
        )
      end
    end

    context 'for a lunchlady automation' do
      before do
        account.update(available_balance: 200_000, current_balance: 200_000)
        automation.update(disbursement_strategy: Automation::LUNCH_LADY)
        automation_instance.update(
          tran: create(:tran, amount_in_cents: 100_000)
        )
      end

      it 'notifies the user when processed' do
        expect { subject.process }.to change {
          ActivityEvent.where(
            event: Activity::AutomationPlus::AutomationSucceeded::EVENT,
            user: account.users
          ).count
        }.by(2)
      end

      it 'automates an internal book transfer', :aggregate_failures do
        # expect { subject.process }.to change(Transfer, :count).by(1)
        subject.process
        xfer = subject.transfers.first
        expect(xfer).to have_attributes(
          from: account,
          to: account,
          amount_in_cents: 1200,
          process_on: Date.today,
          creator: user,
          source: automation_instance,
          service: 'on-demand',
          limit_type: 'zeta_book'
        )
        expect(xfer.persisted?).to eq true
        expect(xfer.processed_at).to_not eq nil
        expect(xfer.status).to eq 'sent'
        expect(xfer.trans).to_not be_empty
        expect(subject.automation_instance.processed_at).to_not eq nil
        expect(subject.automation_instance.status).to eq 'sent'
        expect(subject.automation_instance.results).to_not eq({})
      end

      it 'stores results correctly', :aggregate_failures do
        subject.process
        expect(
          automation_instance.reload.automation_disbursements.find_by(
            target: goal
          )
        ).to have_attributes(
          amount_in_cents: 12_00,
          transfer_id: subject.transfers.first.id,
          error_message: nil
        )
      end

      context 'when fallback to ATS occurs' do
        before do
          automation.update(fallback_to_ats: true)
          automation_instance.update(
            tran: create(:tran, amount_in_cents: 100_00)
          )
        end

        it 'records those results as well' do
          expect do
            subject.process
          end.to(
            change do
              automation_instance.values_at(
                :fallback_used,
                :fallback_amount_in_cents
              )
            end.from([false, nil]).to([true, 24_00])
          )
        end
      end
    end
  end
end
