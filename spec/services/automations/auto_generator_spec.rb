require 'rails_helper'

RSpec.describe Automations::AutoGenerator do
  # Tuesday, January 28, 2025 - Happy Lunar New Year's Eve!
  let(:today) { Date.new(2025, 1, 28) }
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  subject { described_class.new(subaccount_ids:, source:) }
  let!(:bill) do
    create(
      :bill,
      name: 'A',
      account:,
      creator: account.users.first,
      starts_on: Date.current,
      day_one: 1,
      day_two: 15,
      amount_in_cents: 100_00,
      frequency: 'monthly',
      reserve_mode: 'manual'
    )
  end
  let!(:goal) do
    create(
      :goal,
      nickname: 'B',
      account:,
      creator: account.users.first,
      target_amount_in_cents: 5_000_00,
      target_date: today + 1.year
    )
  end
  let!(:targetless_goal) do
    create(
      :goal,
      nickname: 'C',
      account:,
      creator: account.users.first,
      target_amount_in_cents: 0,
      target_date: nil
    )
  end

  let(:subaccount_ids) { [bill.bill_reserve.id, goal.id, targetless_goal.id] }

  before do
    Timecop.freeze(today)
  end
  after do
    Timecop.return
  end

  describe '#creation_params' do
    context 'with a PaycheckStream source' do
      let(:source) do
        create(
          :paycheck_stream,
          account:,
          latest_amount_in_cents: 1_000_00,
          day_one: 1,
          day_two: 15,
          frequency: 'every_other_week',
          name: 'Shiny New Paycheck'
        )
      end

      it 'provides the expected predictions', :aggregate_failures do
        expect(subject.creation_params).to have_attributes(
          account_id: account.id,
          active: true,
          amount_in_cents: 1_000_00,
          automation_id_to_replace: nil,
          automation_type: 'Paycheck',
          day_one: 1,
          day_two: 15,
          disbursement_strategy: 'lunchlady',
          fallback_to_ats: false,
          frequency: 'every_other_week',
          name: source.company_name,
          owner_id: nil,
          source_id: source.id,
          source_type: 'PaycheckStream',
          starts_on: Date.current,
          next_predicted_date: source.next_occurrence_at
        )

        suggestions = subject
                      .creation_params
                      .disbursement_suggestions
                      .sort_by { |suggestion| suggestion.to.name }

        expect(suggestions.first)
          .to have_attributes(
            to: bill.bill_reserve,
            amount_in_cents: 5000,
            total_needed_in_cents: 5000,
            other_contribution_amount_in_cents: 0,
            total_other_contribution_over_time: 0,
            automation_instance_count: 2
          )

        expect(suggestions.second)
          .to have_attributes(
            to: goal,
            amount_in_cents: 192_31,
            total_needed_in_cents: 192_31,
            other_contribution_amount_in_cents: 0,
            total_other_contribution_over_time: 0,
            automation_instance_count: 26
          )
        expect(suggestions.third)
          .to have_attributes(
            to: targetless_goal,
            amount_in_cents: 1_00,
            total_needed_in_cents: nil,
            other_contribution_amount_in_cents: 0,
            total_other_contribution_over_time: nil,
            automation_instance_count: nil
          )
      end
    end

    context 'with an AutomationDisbursement source' do
      let(:parent_automation) do
        create(
          :automation,
          :with_rules,
          frequency: 'monthly'
        )
      end
      let(:source) do
        create(
          :automation_disbursement,
          source: parent_automation.automation_rules.first,
          amount_in_cents: 100_00
        )
      end

      it 'provides the expected predictions', :aggregate_failures do
        expect(subject.creation_params).to have_attributes(
          account_id: account.id,
          active: true,
          amount_in_cents: 100_00,
          automation_id_to_replace: nil,
          automation_type: 'RecurringDeposit',
          day_one: parent_automation.day_one,
          day_two: parent_automation.day_two,
          disbursement_strategy: 'lunchlady',
          fallback_to_ats: false,
          frequency: parent_automation.frequency,
          name: "#{parent_automation.creator.first_name.possessive} automation to Team #{account.team.name}",
          owner_id: nil,
          source_id: source.id,
          source_type: 'AutomationDisbursement',
          starts_on: Date.current,
          next_predicted_date: parent_automation.next_predicted_date

        )

        suggestions = subject
                      .creation_params
                      .disbursement_suggestions
                      .sort_by { |suggestion| suggestion.to.name }

        expect(suggestions.first)
          .to have_attributes(
            to: bill.bill_reserve,
            amount_in_cents: 100_00,
            total_needed_in_cents: 100_00,
            other_contribution_amount_in_cents: 0,
            total_other_contribution_over_time: 0,
            automation_instance_count: 1
          )

        expect(suggestions.second)
          .to have_attributes(
            to: goal,
            amount_in_cents: 416_67,
            total_needed_in_cents: 416_67,
            other_contribution_amount_in_cents: 0,
            total_other_contribution_over_time: 0,
            automation_instance_count: 12
          )
        expect(suggestions.third)
          .to have_attributes(
            to: targetless_goal,
            amount_in_cents: 1_00,
            total_needed_in_cents: nil,
            other_contribution_amount_in_cents: 0,
            total_other_contribution_over_time: nil,
            automation_instance_count: nil
          )
      end
    end

    context 'with a Tran source' do
      let(:source) { create(:tran, account:) }

      it 'provides the expected predictions', :aggregate_failures do
        expect(subject.creation_params).to have_attributes(
          account_id: account.id,
          active: true,
          amount_in_cents: source.amount_in_cents,
          automation_id_to_replace: nil,
          automation_type: 'RecurringDeposit',
          day_one: today.wday + 1,
          day_two: nil,
          disbursement_strategy: 'lunchlady',
          fallback_to_ats: false,
          frequency: 'every_other_week',
          name: source.name,
          owner_id: nil,
          source_id: source.id,
          source_type: 'Tran',
          starts_on: today,
          next_predicted_date: today + 2.weeks
        )

        suggestions = subject
                      .creation_params
                      .disbursement_suggestions
                      .sort_by { |suggestion| suggestion.to.name }

        expect(suggestions.first)
          .to have_attributes(
            to: bill.bill_reserve,
            amount_in_cents: 5000,
            total_needed_in_cents: 5000,
            other_contribution_amount_in_cents: 0,
            total_other_contribution_over_time: 0,
            automation_instance_count: 2
          )

        expect(suggestions.second)
          .to have_attributes(
            to: goal,
            amount_in_cents: 192_31,
            total_needed_in_cents: 192_31,
            other_contribution_amount_in_cents: 0,
            total_other_contribution_over_time: 0,
            automation_instance_count: 26
          )
        expect(suggestions.third)
          .to have_attributes(
            to: targetless_goal,
            amount_in_cents: 1_00,
            total_needed_in_cents: nil,
            other_contribution_amount_in_cents: 0,
            total_other_contribution_over_time: nil,
            automation_instance_count: nil
          )
      end
    end

    context 'with a RecurringTransfer source' do
      let(:counterparty) { create(:counterparty, creator: user) }
      let(:source) do
        create(
          :recurring_transfer,
          account:,
          amount_in_cents: 100_00,
          day_one: 1,
          day_two: 15,
          frequency: 'semi_monthly',
          to: account,
          from: counterparty
        )
      end

      it 'provides the expected predictions', :aggregate_failures do
        expect(subject.creation_params).to have_attributes(
          account_id: account.id,
          active: true,
          amount_in_cents: 100_00,
          automation_id_to_replace: nil,
          automation_type: 'RecurringDeposit',
          day_one: 1,
          day_two: 15,
          disbursement_strategy: 'lunchlady',
          fallback_to_ats: false,
          frequency: 'semi_monthly',
          name: counterparty.name,
          owner_id: nil,
          source_id: source.id,
          source_type: 'RecurringTransfer',
          starts_on: today,
          next_predicted_date: source.schedule_calc.next_date
        )

        suggestions = subject
                      .creation_params
                      .disbursement_suggestions
                      .sort_by { |suggestion| suggestion.to.name }

        expect(suggestions.first)
          .to have_attributes(
            to: bill.bill_reserve,
            amount_in_cents: 5000,
            total_needed_in_cents: 5000,
            other_contribution_amount_in_cents: 0,
            total_other_contribution_over_time: 0,
            automation_instance_count: 2
          )

        expect(suggestions.second)
          .to have_attributes(
            to: goal,
            amount_in_cents: 200_00,
            total_needed_in_cents: 200_00,
            other_contribution_amount_in_cents: 0,
            total_other_contribution_over_time: 0,
            automation_instance_count: 25
          )
        expect(suggestions.third)
          .to have_attributes(
            to: targetless_goal,
            amount_in_cents: 1_00,
            total_needed_in_cents: nil,
            other_contribution_amount_in_cents: 0,
            total_other_contribution_over_time: nil,
            automation_instance_count: nil
          )
      end
    end

    context 'with an existing Automation' do
      let(:counterparty) { create(:counterparty, creator: user) }
      let(:other_counterparty) do
        create(:counterparty, creator: user, name: 'D')
      end
      let(:recurring_xfer) do
        create(
          :recurring_transfer,
          account:,
          amount_in_cents: 250_00,
          day_one: 3,
          frequency: 'weekly',
          to: account,
          from: counterparty
        )
      end

      let!(:source) do
        result = create(
          :automation,
          :with_rules,
          account:,
          type: 'RecurringDeposit',
          amount_in_cents: 250_00,
          frequency: 'weekly',
          day_one: 3,
          day_two: nil,
          source: recurring_xfer,
          disbursement_strategy: 'user_defined',
          name: 'Boop Toot',
          activated_at: 1.month.ago,
          disbursements: [
            {
              target: bill.bill_reserve,
              amount_in_cents: 5_00
            },
            {
              target: other_counterparty,
              amount_in_cents: 30_00
            }
          ]
        )
        Automation.find(result.id) # factory is not returning the correct type?
      end

      it 'provides the expected predictions', :aggregate_failures do
        expect(subject.creation_params).to have_attributes(
          account_id: account.id,
          active: true,
          amount_in_cents: 250_00,
          automation_id_to_replace: source.id,
          automation_type: 'RecurringDeposit',
          day_one: 3,
          day_two: nil,
          disbursement_strategy: 'user_defined',
          fallback_to_ats: false,
          frequency: 'weekly',
          name: 'Boop Toot',
          owner_id: nil,
          source_id: recurring_xfer.id,
          source_type: 'RecurringTransfer',
          starts_on: today,
          next_predicted_date: source.next_predicted_date
        )

        suggestions = subject
                      .creation_params
                      .disbursement_suggestions
                      .sort_by { |suggestion| suggestion.to.name }
        expect(suggestions.first)
          .to have_attributes(
            to: bill.bill_reserve,
            amount_in_cents: 5_00,
            total_needed_in_cents: 23_10,
            other_contribution_amount_in_cents: 0,
            total_other_contribution_over_time: 0,
            automation_instance_count: 4.334
          )

        expect(suggestions.second)
          .to have_attributes(
            to: goal,
            amount_in_cents: 96_16,
            total_needed_in_cents: 96_16,
            other_contribution_amount_in_cents: 0,
            total_other_contribution_over_time: 0,
            automation_instance_count: 52
          )

        expect(suggestions.third)
          .to have_attributes(
            to: targetless_goal,
            amount_in_cents: 1_00,
            total_needed_in_cents: nil,
            other_contribution_amount_in_cents: 0,
            total_other_contribution_over_time: nil,
            automation_instance_count: nil
          )

        expect(suggestions.fourth).to have_attributes(
          to: other_counterparty,
          amount_in_cents: 30_00
        )
      end
    end
  end
end
