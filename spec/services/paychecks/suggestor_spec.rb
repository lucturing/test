require 'rails_helper'

RSpec.describe Paychecks::Suggestor do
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

  let(:paycheck_frequency) { 'weekly' }
  let(:subject) do
    described_class.new(account: account, frequency: paycheck_frequency)
  end

  describe '#suggestions' do
    context 'for a weekly paycheck' do
      let(:paycheck_frequency) { 'weekly' }

      context 'and a weekly bill' do
        let(:frequency) { 'weekly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [
              OpenStruct.new(
                to: bill.bill_reserve,
                total_needed_in_cents: 100_00,
                amount_in_cents: 100_00,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 1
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
                paycheck_instance_count: 2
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
                total_needed_in_cents: 50_00,
                amount_in_cents: 50_00,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 2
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
                total_needed_in_cents: 20_00,
                amount_in_cents: 20_00,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 5
              )
            ]
          )
        end
      end
    end

    context 'for a every_other_week paycheck' do
      let(:paycheck_frequency) { 'every_other_week' }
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
                paycheck_instance_count: 0.5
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
                paycheck_instance_count: 1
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
                total_needed_in_cents: 50_00,
                amount_in_cents: 50_00,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 2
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
                paycheck_instance_count: 2
              )
            ]
          )
        end
      end
    end

    context 'for a semi_monthly paycheck' do
      let(:paycheck_frequency) { 'semi_monthly' }
      context 'and a weekly bill' do
        let(:frequency) { 'weekly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [
              OpenStruct.new(
                to: bill.bill_reserve,
                total_needed_in_cents: 250_00,
                amount_in_cents: 250_00,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 0.4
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
                total_needed_in_cents: 149_26,
                amount_in_cents: 149_26,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 0.67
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
                paycheck_instance_count: 1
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
                paycheck_instance_count: 2
              )
            ]
          )
        end
      end
    end

    context 'for a monthly paycheck' do
      let(:paycheck_frequency) { 'monthly' }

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
                total_needed_in_cents: 500_00,
                amount_in_cents: 500_00,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 0.2
              ),
              OpenStruct.new(
                to: goal,
                total_needed_in_cents: 92_30,
                amount_in_cents: 92_30, # its not a full 12 months based on today
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 13
              )
            ]
          )
        end

        context 'and a partner already is disbursing money to the goal' do
          let(:paycheck) do
            create(:paycheck, account: account, frequency: 'semi_monthly')
          end
          let!(:paycheck_rule) do
            create(:paycheck_rule, paycheck: paycheck).tap do |pr|
              pr.automation_disbursements.create(
                target: goal,
                amount_in_cents: 20_00
              )
            end
          end

          it 'suggests the goal with the right amounts' do
            expect(subject.suggestions).to match_array(
              [
                OpenStruct.new(
                  to: bill.bill_reserve,
                  total_needed_in_cents: 500_00,
                  amount_in_cents: 500_00,
                  other_contribution_amount_in_cents: 0,
                  total_other_contribution_over_time: 0,
                  paycheck_instance_count: 0.2
                ),
                OpenStruct.new(
                  to: goal,
                  total_needed_in_cents: 92_30,
                  amount_in_cents: 72_30,
                  other_contribution_amount_in_cents: 20_00,
                  total_other_contribution_over_time: 260_00,
                  paycheck_instance_count: 13
                )
              ]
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
                total_needed_in_cents: 500_00,
                amount_in_cents: 500_00,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 0.2
              )
            ]
          )
        end

        context 'and a partner already is disbursing money to the bill' do
          let(:paycheck) do
            create(:paycheck, account: account, frequency: 'semi_monthly')
          end
          let!(:paycheck_rule) do
            create(:paycheck_rule, paycheck: paycheck).tap do |pr|
              pr.automation_disbursements.create(
                target: bill.bill_reserve,
                amount_in_cents: 20_00
              )
            end
          end

          it 'suggests the bill with the right amounts for a semi-monthly other paycheck' do
            expect(subject.suggestions).to eq(
              [
                OpenStruct.new(
                  to: bill.bill_reserve,
                  total_needed_in_cents: 500_00,
                  amount_in_cents: 460_00,
                  other_contribution_amount_in_cents: 40_00, # $20 semi monthly
                  total_other_contribution_over_time: 40_00,
                  paycheck_instance_count: 0.2
                )
              ]
            )
          end

          it 'suggests the bill with the right amounts for a monthly other paycheck being overfunded' do
            paycheck.update(frequency: 'monthly')
            paycheck_rule.automation_disbursements.last.update(
              amount_in_cents: 2200_00
            )
            expect(subject.suggestions).to eq(
              [
                OpenStruct.new(
                  to: bill.bill_reserve,
                  total_needed_in_cents: 500_00,
                  amount_in_cents: 0,
                  other_contribution_amount_in_cents: 2200_00, # $2200 monthly over 5 weeks is $440
                  total_other_contribution_over_time: 2200_00,
                  paycheck_instance_count: 0.2
                )
              ]
            )
          end

          it 'suggests the bill with the right amounts for a every_other_week other paycheck',
             :focus do
            paycheck.update(frequency: 'every_other_week')
            expect(subject.suggestions).to eq(
              [
                OpenStruct.new(
                  to: bill.bill_reserve,
                  total_needed_in_cents: 500_00,
                  amount_in_cents: 450_00,
                  other_contribution_amount_in_cents: 50_00,
                  total_other_contribution_over_time: 50_00,
                  paycheck_instance_count: 0.2
                )
              ]
            )
          end

          it 'suggests the bill with the right amounts for a monthly other paycheck' do
            paycheck.update(frequency: 'monthly')
            expect(subject.suggestions).to eq(
              [
                OpenStruct.new(
                  to: bill.bill_reserve,
                  total_needed_in_cents: 500_00,
                  amount_in_cents: 495_00,
                  other_contribution_amount_in_cents: 5_00,
                  total_other_contribution_over_time: 20_00,
                  paycheck_instance_count: 0.2
                )
              ]
            )
          end
        end
      end

      context 'and a every_other_week bill' do
        let(:frequency) { 'every_other_week' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [
              OpenStruct.new(
                to: bill.bill_reserve,
                total_needed_in_cents: 303_04,
                amount_in_cents: 303_04,
                other_contribution_amount_in_cents: 0,
                total_other_contribution_over_time: 0,
                paycheck_instance_count: 0.33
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
                paycheck_instance_count: 0.5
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
                paycheck_instance_count: 1
              )
            ]
          )
        end
      end
    end
  end
end
