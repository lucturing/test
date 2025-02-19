require 'rails_helper'

RSpec.describe AutomationInstances::ProcessingQualifier do
  let(:account) { create(:account, :with_limits) }
  let(:name) { 'My Paycheck' }
  let(:user) { account.users.first }
  let(:automation) do
    create(
      :automation,
      account:,
      created_at: 1.day.ago
    )
  end
  let(:goal) { create(:goal, account:) }
  let(:automation_rule) do
    create(:automation_rule, automation:).tap do |pr|
      pr.automation_disbursements.create(target: goal, amount_in_cents: 100_000)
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
      amount_in_cents: 120_000,
      direct_deposit: true,
      account:,
      name:
    )
  end
  subject { described_class.new(tx:) }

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
            name:,
            account:,
            amount_in_cents: 100_000,
            disbursement_strategy: strategy
          )
        end
      end

      let(:bill) do
        Timecop.freeze(today) do
          create(
            :bill,
            :manual,
            account:,
            amount_in_cents: 10_00,
            frequency: 'weekly',
            day_one: (today + 2.days).wday
          )
        end
      end
      let(:automation_rule) do
        create(:automation_rule, automation:).tap do |pr|
          pr.automation_disbursements.create(
            target: bill.bill_reserve,
            amount_in_cents: 100_000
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
              account:,
              name:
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
                account:,
                name:
              )
            end
            let(:bill) do
              Timecop.freeze(today) do
                create(
                  :bill,
                  :manual,
                  account:,
                  amount_in_cents: 300_000,
                  frequency: 'weekly',
                  day_one: (today + 2.days).wday
                )
              end
            end

            it 'returns the matching instance' do
              expect(subject.matching_instances).to eq [automation_instance]
            end
          end
        end

        context 'if the paycheck TX amount would not be enough for 50% of what the lunchlady wants to disburse' do
          let(:automation) do
            Timecop.freeze(today) do
              create(
                :automation,
                :with_paycheck_stream,
                starts_on: today - 1.day,
                created_at: today - 1.day,
                name:,
                account:,
                amount_in_cents: 100_000,
                disbursement_strategy: strategy
              )
            end
          end

          let(:tx) do
            create(
              :tran,
              occurred_at: today,
              amount_in_cents: 9_99, # $20 needed for single bill
              direct_deposit: true,
              incoming_ach_datum: create(:incoming_ach_datum,
                                         paycheck_stream: automation.source),
              account:,
              name:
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
              account:,
              name:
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
          name:,
          account:,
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
          account:,
          source: source_automation_instance,
          to: account,
          amount_in_cents: 100_000
        )
      end

      let(:tx) do
        create(
          :tran,
          occurred_at: Date.today,
          amount_in_cents: 100_000,
          transfer: xfer,
          account:,
          name:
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
            automation_rule:,
            process_on: 1.week.ago,
            tran: tx
          )
        end

        it 'returns nothing' do
          expect(subject.matching_instances).to eq []
        end
      end
    end

    context 'for a recurring TX deposit' do
      let(:name) { 'SquirrelCash' }
      let(:automation) do
        create(:automation, :with_tran, name:, account:)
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
          name:,
          account:
        )
      end

      before do
        tx.update(
          transfer_id:
            create(
              :transfer,
              creator: user,
              account:,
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

        it 'returns the instance even if the tx isnt for enough money' do
          tx.update(amount_in_cents: 500_00)
          expect(subject.matching_instances).to eq [automation_instance]
        end
      end
    end

    context 'for a paycheck stream deposit' do
      let(:automation) do
        create(
          :automation,
          :with_paycheck_stream,
          name:,
          account:,
          created_at: 1.day.ago
        )
      end

      before do
        tx.update(
          recurring_item_stream_id: nil,
          incoming_ach_datum: create(
            :incoming_ach_datum,
            account:,
            paycheck_stream: automation.source
          )
        )
      end

      context 'when one instance matches' do
        it 'returns the singular matching automation instance if found' do
          expect(subject.matching_instances).to eq [automation_instance]
        end

        it 'runs if the TX is for at least 50% of the amount' do
          tx.update(amount_in_cents: 500_00)
          expect(subject.matching_instances).to eq [automation_instance]
        end

        it 'doesnt return the instance unless the tx is for enough money' do
          tx.update(amount_in_cents: 400_00)
          expect(subject.matching_instances).to eq []
          expect(
            automation_instance.reload.matched_nsf_tran_ids
          ).to contain_exactly(tx.id.to_s)
        end
      end
    end
  end
end
