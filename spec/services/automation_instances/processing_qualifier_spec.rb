require 'rails_helper'

RSpec.describe AutomationInstances::ProcessingQualifier do
  let(:account) { create(:account, :with_limits) }
  let(:name) { 'My Paycheck' }
  let(:ris) do
    create(
      :recurring_item_stream,
      flow: 'paycheck',
      source: account,
      merchant_name: name
    )
  end
  let(:user) { account.users.first }
  let(:automation) do
    create(
      :automation,
      account: account,
      created_at: 1.day.ago,
      recurring_item_stream: ris
    )
  end
  let(:goal) { create(:goal, account: account) }
  let(:automation_rule) do
    create(:automation_rule, automation: automation).tap do |pr|
      pr.automation_disbursements.create(target: goal, amount_in_cents: 1000_00)
    end
  end
  let!(:automation_instance) do
    automation_rule
      .automation_instances
      .first
      .tap { |pi| pi.update(process_on: Date.current + 1.day) }
  end
  let!(:future_automation_instance) do
    automation_rule.automation_instances.create(process_on: 15.days.from_now)
  end

  let(:tx) do
    create(
      :tran,
      occurred_at: Date.today,
      amount_in_cents: 1200_00,
      direct_deposit: true,
      recurring_item_stream: ris,
      account: account,
      name: name
    )
  end
  subject { described_class.new(tx: tx) }

  describe '#processable_range' do
    it 'returns the expected range' do
      expect(subject.processable_range).to eq(
        5.days.ago.to_date..5.days.from_now.to_date
      )
    end
  end

  describe '#matching_instances' do
    describe 'processing guard clauses' do
      let(:name) { 'Meeple morp LLC' }
      let(:automation) do
        Timecop.freeze(today) do
          create(
            :automation,
            :with_tran,
            starts_on: today - 1.day,
            created_at: today - 1.day,
            name: name,
            account: account,
            amount_in_cents: 1000_00,
            disbursement_strategy: strategy
          )
        end
      end

      let(:bill) do
        create(
          :bill,
          :manual,
          account: account,
          amount_in_cents: 10_00,
          frequency: 'weekly',
          day_one: (today + 2.days).wday
        )
      end
      let(:automation_rule) do
        create(:automation_rule, automation: automation).tap do |pr|
          pr.automation_disbursements.create(
            target: bill.bill_reserve,
            amount_in_cents: 1000_00
          )
        end
      end

      let!(:automation_instance) do
        automation_rule
          .automation_instances
          .first
          .tap { |pi| pi.update(process_on: today + 1.day) }
      end

      # Choosing a random business day to avoid schedule-based flappers
      let(:today) { Date.parse('2024-02-20') }
      before { Timecop.freeze(today) }
      after { Timecop.return }

      context 'for a lunchlady disbursement strategy' do
        let(:strategy) { Automation::LUNCH_LADY }

        context 'if the TX amount is >= 90% of what the lunchlady wants to disburse' do
          let(:tx) do
            create(
              :tran,
              occurred_at: today,
              amount_in_cents: 90_00, # only 20_00 needed for single bill
              direct_deposit: true,
              account: account,
              name: name
            )
          end

          it 'returns the matching instance' do
            expect(subject.matching_instances).to eq [automation_instance]
          end

          context 'but the lunchlady has earmarked a larger amount than the estimated amount for disbursement' do
            let(:tx) do
              create(
                :tran,
                occurred_at: today,
                amount_in_cents: 900_00, # 6000_00 needed for single bill, but still 90% of expected deposit
                direct_deposit: true,
                account: account,
                name: name
              )
            end
            let(:bill) do
              create(
                :bill,
                :manual,
                account: account,
                amount_in_cents: 3000_00,
                frequency: 'weekly',
                day_one: (today + 2.days).wday
              )
            end

            it 'returns the matching instance' do
              expect(subject.matching_instances).to eq [automation_instance]
            end
          end
        end

        context 'if the paycheck TX amount would not be enough for 50% of what the lunchlady wants to disburse' do
          let(:tx) do
            create(
              :tran,
              occurred_at: today,
              amount_in_cents: 2_00, # 20 needed for single bill
              direct_deposit: true,
              account: account,
              name: name
            )
          end
          it 'does not return the matching instance' do
            expect(subject.matching_instances).to eq []
          end
        end
      end

      context 'for a user-defined disbursement strategy' do
        let(:strategy) { Automation::USER_DEFINED }

        context 'if the TX amount is >= 90% of what the user wants to disburse' do
          it 'returns the matching instance' do
            expect(subject.matching_instances).to eq [automation_instance]
          end
        end

        context 'if the TX amount is less than 90% of what the user wants to disburse' do
          let(:tx) do
            create(
              :tran,
              occurred_at: today,
              amount_in_cents: 800_00,
              direct_deposit: true,
              account: account,
              name: name
            )
          end
          it 'does not return the matching instance' do
            expect(subject.matching_instances).to eq []
          end
        end
      end
    end

    context 'for an automation disbursement' do
      let(:name) { 'Bobs ur uncle' }

      let(:automation) do
        create(
          :automation,
          :with_automation_disbursement,
          amount_in_cents: 100_00,
          name: name,
          account: account,
          source: source_automation_disbursement
        )
      end

      let(:source_automation) do
        create(:automation, name: 'Mama Bear', account: create(:account))
      end
      let(:source_automation_rule) do
        create(:automation_rule, automation: source_automation)
      end
      let!(:source_automation_disbursement) do
        create(
          :automation_disbursement,
          source: source_automation_rule,
          target: account,
          amount_in_cents: 100_00
        )
      end
      let(:source_automation_instance) do
        create(
          :automation_instance,
          automation_rule: source_automation_rule,
          process_on: 1.day.ago
        )
      end
      let!(:source_automation_disbursement_instance) do
        create(
          :automation_disbursement,
          source: source_automation_instance,
          target: account,
          amount_in_cents: 100_00
        )
      end
      let!(:xfer) do
        create(
          :transfer,
          creator: user,
          account: account,
          source: source_automation_instance,
          to: account,
          amount_in_cents: 1000_00
        )
      end

      let(:tx) do
        create(
          :tran,
          occurred_at: Date.today,
          amount_in_cents: 1000_00,
          transfer: xfer,
          account: account,
          name: name
        )
      end

      context 'when one instance matches' do
        it 'returns the singular matching automation instance if found' do
          expect(subject.matching_instances).to eq [automation_instance]
        end

        it 'doesnt return the instance unless the tx is for enough money' do
          tx.update(amount_in_cents: 500_00)
          expect(subject.matching_instances).to eq []
          expect(
            automation_instance.reload.matched_nsf_tran_ids
          ).to contain_exactly(tx.id.to_s)
        end
      end

      context 'when the tx is already associated to an automation instance' do
        let!(:older_automation_instance) do
          create(
            :automation_instance,
            automation_rule: automation_rule,
            process_on: 1.week.ago,
            tran: tx
          )
        end

        it 'returns nothing' do
          expect(subject.matching_instances).to eq []
        end
      end
    end

    context 'for a recurring item stream' do
      context 'when one instance matches' do
        it 'returns the singular matching automation instance if found' do
          expect(subject.matching_instances).to eq [automation_instance]
        end

        it 'returns the instance even if the tx is not for enough money' do
          tx.update(amount_in_cents: 500_00)
          expect(subject.matching_instances).to eq [automation_instance]
        end
      end

      context 'when one instance matches and the tx isnt associated to the RIS' do
        it 'returns the singular matching automation instance if found' do
          tx.update(recurring_item_stream: nil)
          expect(subject.matching_instances).to eq [automation_instance]
        end
      end

      context 'when none match' do
        before { automation_instance.update(process_on: 6.days.ago) }

        it 'returns an empty array' do
          expect(subject.matching_instances).to eq []
        end
      end

      context 'when multiple instances match' do
        let!(:second_automation_instance) do
          create(
            :automation_instance,
            automation_rule: automation_rule,
            process_on: 1.day.ago
          )
        end

        it 'returns the singular matching automation instances if found' do
          expect(subject.matching_instances).to match_array [
                        automation_instance,
                        second_automation_instance
                      ]
        end

        it 'doesnt return already processed instances' do
          second_automation_instance.update(processed_at: Time.current)
          expect(subject.matching_instances).to eq [automation_instance]
        end
      end
    end

    context 'for a recurring TX deposit' do
      let(:name) { 'SquirrelCash' }
      let(:automation) do
        create(:automation, :with_tran, name: name, account: account)
      end

      context 'when one instance matches' do
        it 'returns the singular matching automation instance if found' do
          expect(subject.matching_instances).to eq [automation_instance]
        end

        it 'runs if the TX is for at least 90% of the amount' do
          tx.update(amount_in_cents: 900_00)
          expect(subject.matching_instances).to eq [automation_instance]
        end

        it 'doesnt return the instance unless the tx is for enough money' do
          tx.update(amount_in_cents: 500_00)
          expect(subject.matching_instances).to eq []
          expect(
            automation_instance.reload.matched_nsf_tran_ids
          ).to contain_exactly(tx.id.to_s)
        end
      end
    end

    context 'for a recurring transfer deposit' do
      let(:automation) do
        create(
          :automation,
          :with_recurring_transfer,
          name: name,
          account: account
        )
      end

      before do
        tx.update(
          transfer_id:
            create(
              :transfer,
              creator: user,
              account: account,
              recurring_transfer: automation.source
            ).id
        )
      end

      context 'when one instance matches' do
        it 'returns the singular matching automation instance if found' do
          expect(subject.matching_instances).to eq [automation_instance]
        end

        it 'runs if the TX is for at least 90% of the amount' do
          tx.update(amount_in_cents: 900_00)
          expect(subject.matching_instances).to eq [automation_instance]
        end

        it 'doesnt return the instance unless the tx is for enough money' do
          tx.update(amount_in_cents: 500_00)
          expect(subject.matching_instances).to eq []
          expect(
            automation_instance.reload.matched_nsf_tran_ids
          ).to contain_exactly(tx.id.to_s)
        end
      end
    end
  end
end
