require 'rails_helper'

RSpec.describe Automations::Suggestor do
  let(:account) { create(:account) }
  let(:frequency) { 'monthly' }
  let!(:bill) do
    create(
      :bill,
      account: account,
      creator: account.users.first,
      starts_on: Date.current,
      day_one: 1,
      day_two: 15,
      amount_in_cents: 100_00,
      frequency: frequency,
      reserve_mode: 'manual'
    )
  end

  let(:automation_frequency) { 'weekly' }
  let(:subject) do
    described_class.new(account: account, frequency: automation_frequency)
  end

  describe '#suggestions' do
    context 'for a weekly paycheck' do
      let(:automation_frequency) { 'weekly' }

      context 'and a weekly bill' do
        let(:frequency) { 'weekly' }

        #paid weekly & bill due weekly
        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [
              OpenStruct.new(
                to: bill.bill_reserve,
                total_needed_in_cents: 100_00,
                amount_in_cents: 100_00,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 1,
                automation_instance_count: 1
              )
            ]
          )
        end
      end

      context 'and a every_other_week bill' do
        let(:frequency) { 'every_other_week' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [
              OpenStruct.new(
                to: bill.bill_reserve,
                total_needed_in_cents: 50_00,
                amount_in_cents: 50_00,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 2,
                automation_instance_count: 2
              )
            ]
          )
        end
      end

      context 'and a semi_monthly bill' do
        let(:frequency) { 'semi_monthly' }

        # paid weekly, bill due semi monthly
        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [
              OpenStruct.new(
                to: bill.bill_reserve,
                total_needed_in_cents: 4620,
                amount_in_cents: 4620, # multiplier is 0.4
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 2.167,
                automation_instance_count: 2.167
              )
            ]
          )
        end
      end

      context 'and a monthly bill' do
        let(:frequency) { 'monthly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [
              OpenStruct.new(
                to: bill.bill_reserve,
                total_needed_in_cents: 2310,
                amount_in_cents: 2310,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 4.334,
                automation_instance_count: 4.334
              )
            ]
          )
        end
      end
    end

    context 'for a every_other_week paycheck' do
      let(:automation_frequency) { 'every_other_week' }
      context 'and a weekly bill' do
        let(:frequency) { 'weekly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [
              OpenStruct.new(
                to: bill.bill_reserve,
                total_needed_in_cents: 200_00,
                amount_in_cents: 200_00,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 0.5,
                automation_instance_count: 0.5
              )
            ]
          )
        end
      end

      context 'and a every_other_week bill' do
        let(:frequency) { 'every_other_week' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [
              OpenStruct.new(
                to: bill.bill_reserve,
                total_needed_in_cents: 100_00,
                amount_in_cents: 100_00,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 1,
                automation_instance_count: 1
              )
            ]
          )
        end
      end

      context 'and a semi_monthly bill' do
        let(:frequency) { 'semi_monthly' }

        # every other week paycheck, semi monthly bill
        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [
              OpenStruct.new(
                to: bill.bill_reserve,
                total_needed_in_cents: 9230,
                amount_in_cents: 9230,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 1.084,
                automation_instance_count: 1.084
              )
            ]
          )
        end
      end

      context 'and a monthly bill' do
        let(:frequency) { 'monthly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [
              OpenStruct.new(
                to: bill.bill_reserve,
                total_needed_in_cents: 4620,
                amount_in_cents: 4620,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 2.167,
                automation_instance_count: 2.167
              )
            ]
          )
        end
      end
    end

    context 'for a semi_monthly paycheck' do
      let(:automation_frequency) { 'semi_monthly' }
      context 'and a weekly bill' do
        let(:frequency) { 'weekly' }

        # paid semi monthly, bill weekly
        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [
              OpenStruct.new(
                to: bill.bill_reserve,
                total_needed_in_cents: 21_670,
                amount_in_cents: 21_670,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 0.462,
                automation_instance_count: 0.462
              )
            ]
          )
        end
      end

      context 'and a every_other_week bill' do
        let(:frequency) { 'every_other_week' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [
              OpenStruct.new(
                to: bill.bill_reserve,
                total_needed_in_cents: 10_840,
                amount_in_cents: 10_840,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 0.923,
                automation_instance_count: 0.923
              )
            ]
          )
        end
      end

      context 'and a semi_monthly bill' do
        let(:frequency) { 'semi_monthly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [
              OpenStruct.new(
                to: bill.bill_reserve,
                total_needed_in_cents: 100_00,
                amount_in_cents: 100_00,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 1,
                automation_instance_count: 1
              )
            ]
          )
        end
      end

      context 'and a monthly bill' do
        let(:frequency) { 'monthly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [
              OpenStruct.new(
                to: bill.bill_reserve,
                total_needed_in_cents: 50_00,
                amount_in_cents: 50_00,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 2,
                automation_instance_count: 2
              )
            ]
          )
        end
      end
    end

    context 'for a monthly paycheck' do
      let(:automation_frequency) { 'monthly' }

      context 'and a weekly bill and goal exists' do
        let(:frequency) { 'weekly' }
        let!(:goal) do
          create(
            :goal,
            account: account,
            target_date: 12.months.from_now,
            target_amount_in_cents: 1200_00,
            creator: account.users.first
          )
        end

        it 'suggests the goal with the right amounts' do
          expect(subject.suggestions).to match_array(
            [
              OpenStruct.new(
                to: bill.bill_reserve,
                total_needed_in_cents: 433_40,
                amount_in_cents: 433_40,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 0.231,
                automation_instance_count: 0.231
              ),
              OpenStruct.new(
                to: goal,
                total_needed_in_cents: 92_31,
                amount_in_cents: 92_31,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 13,
                automation_instance_count: 13
              )
            ]
          )
        end

        context 'and a partner already is disbursing money to the goal' do
          let(:automation) do
            create(:automation, account: account, frequency: 'semi_monthly')
          end
          let!(:automation_rule) do
            create(:automation_rule, automation: automation).tap do |pr|
              pr.automation_disbursements.create(
                target: goal,
                amount_in_cents: 20_00
              )
            end
          end

          # monthly paycheck, weekly bill
          it 'suggests the goal with the right amounts' do
            expect(subject.suggestions).to match_array(
              [
                OpenStruct.new(
                  to: bill.bill_reserve,
                  total_needed_in_cents: 433_40,
                  amount_in_cents: 433_40,
                  other_contribution_amount_in_cents: 0,
                  total_other_contribution_over_time: 0,
                  paycheck_instance_count: 0.231,
                  automation_instance_count: 0.231
                ),
                OpenStruct.new(
                  to: goal,
                  total_needed_in_cents: 92_31,
                  amount_in_cents: 52_31,
                  other_contribution_amount_in_cents: 40_00,
                  total_other_contribution_over_time: 520_00,
                  paycheck_instance_count: 13,
                  automation_instance_count: 13
                )
              ]
            )
          end

          it 'suggests the goal with the right amounts when the goal doesnt have a target date or amount' do
            goal.update(target_date: nil, target_amount_in_cents: nil)
            expect(subject.suggestions).to match_array(
              [
                OpenStruct.new(
                  to: bill.bill_reserve,
                  total_needed_in_cents: 433_40,
                  amount_in_cents: 433_40,
                  other_contribution_amount_in_cents: 0,
                  total_other_contribution_over_time: 0,
                  paycheck_instance_count: 0.231,
                  automation_instance_count: 0.231
                ),
                OpenStruct.new(
                  to: goal,
                  total_needed_in_cents: nil,
                  amount_in_cents: nil,
                  other_contribution_amount_in_cents: 40_00,
                  total_other_contribution_over_time: nil,
                  paycheck_instance_count: nil,
                  automation_instance_count: nil
                )
              ]
            )
          end

          it 'suggests the goal with the right amounts when the goal doesnt have a target amount' do
            goal.update(target_amount_in_cents: nil)

            expect(subject.suggestions.select { |s| s.to == goal }.first).to eq(
              OpenStruct.new(
                to: goal,
                total_needed_in_cents: nil,
                amount_in_cents: nil,
                other_contribution_amount_in_cents: 40_00,
                total_other_contribution_over_time: 520_00,
                paycheck_instance_count: 13,
                automation_instance_count: 13
              )
            )
          end

          it 'suggests the goal with the right amounts when the goal doesnt have a target date' do
            goal.update(target_date: nil)

            expect(subject.suggestions.select { |s| s.to == goal }.first).to eq(
              OpenStruct.new(
                to: goal,
                total_needed_in_cents: nil,
                amount_in_cents: nil,
                other_contribution_amount_in_cents: 40_00,
                total_other_contribution_over_time: nil,
                paycheck_instance_count: nil,
                automation_instance_count: nil
              )
            )
          end
        end
      end

      context 'and a weekly bill' do
        let(:frequency) { 'weekly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [
              OpenStruct.new(
                to: bill.bill_reserve,
                total_needed_in_cents: 433_40,
                amount_in_cents: 433_40,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 0.231,
                automation_instance_count: 0.231
              )
            ]
          )
        end

        context 'and a partner already is disbursing money to the bill' do
          let(:automation) do
            create(:automation, account: account, frequency: 'semi_monthly')
          end
          let!(:automation_rule) do
            create(:automation_rule, automation: automation).tap do |pr|
              pr.automation_disbursements.create(
                target: bill.bill_reserve,
                amount_in_cents: 20_00
              )
            end
          end

          # partner is doing semi monthly for $20.
          # This paycheck is monthly. the semi monthly to monthly conversion is 2x
          it 'suggests the bill with the right amounts for a semi-monthly other paycheck' do
            expect(subject.suggestions).to eq(
              [
                OpenStruct.new(
                  to: bill.bill_reserve,
                  total_needed_in_cents: 433_40,
                  amount_in_cents: 393_40,
                  other_contribution_amount_in_cents: 40_00, # $20 semi monthly
                  total_other_contribution_over_time: 920,
                  paycheck_instance_count: 0.231,
                  automation_instance_count: 0.231
                )
              ]
            )
          end

          # partner is doing monthly for $2200
          # this paycheck is monthly. the monthly to monthly conversion is 1x
          it 'suggests the bill with the right amounts for a monthly other paycheck being overfunded' do
            automation.update(frequency: 'monthly')
            automation_rule.automation_disbursements.last.update(
              amount_in_cents: 2200_00
            )
            expect(subject.suggestions).to eq(
              [
                OpenStruct.new(
                  to: bill.bill_reserve,
                  total_needed_in_cents: 433_40,
                  amount_in_cents: 0,
                  other_contribution_amount_in_cents: 2200_00, # $2200 monthly over 5 weeks is $440
                  total_other_contribution_over_time: 506_00,
                  paycheck_instance_count: 0.231,
                  automation_instance_count: 0.231
                )
              ]
            )
          end

          # partner is doing every other week for $20
          # this paycheck is monthly. the every other week to monthly conversion is 2x
          it 'suggests the bill with the right amounts for a every_other_week other paycheck' do
            automation.update(frequency: 'every_other_week')
            expect(subject.suggestions).to eq(
              [
                OpenStruct.new(
                  to: bill.bill_reserve,
                  total_needed_in_cents: 433_40,
                  amount_in_cents: 390_06,
                  other_contribution_amount_in_cents: 43_34,
                  total_other_contribution_over_time: 996.82,
                  paycheck_instance_count: 0.231,
                  automation_instance_count: 0.231
                )
              ]
            )
          end

          it 'suggests the bill with the right amounts for a monthly other paycheck' do
            automation.update(frequency: 'monthly')
            expect(subject.suggestions).to eq(
              [
                OpenStruct.new(
                  to: bill.bill_reserve,
                  total_needed_in_cents: 433_40,
                  amount_in_cents: 413_40,
                  other_contribution_amount_in_cents: 20_00,
                  total_other_contribution_over_time: 460,
                  paycheck_instance_count: 0.231,
                  automation_instance_count: 0.231
                )
              ]
            )
          end
        end
      end

      context 'and a every_other_week bill' do
        let(:frequency) { 'every_other_week' }

        # bill freq is every other week for $100
        # paycheck is monthly. the conversion multiplier is 0.33
        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [
              OpenStruct.new(
                to: bill.bill_reserve,
                total_needed_in_cents: 216_70,
                amount_in_cents: 216_70,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 0.462,
                automation_instance_count: 0.462
              )
            ]
          )
        end
      end

      context 'and a semi_monthly bill' do
        let(:frequency) { 'semi_monthly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [
              OpenStruct.new(
                to: bill.bill_reserve,
                total_needed_in_cents: 200_00,
                amount_in_cents: 200_00,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 0.5,
                automation_instance_count: 0.5
              )
            ]
          )
        end
      end

      context 'and a monthly bill' do
        let(:frequency) { 'monthly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [
              OpenStruct.new(
                to: bill.bill_reserve,
                total_needed_in_cents: 100_00,
                amount_in_cents: 100_00,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 1,
                automation_instance_count: 1
              )
            ]
          )
        end
      end
    end
  end
end
