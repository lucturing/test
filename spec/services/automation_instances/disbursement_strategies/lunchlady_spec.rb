require 'rails_helper'

RSpec.describe AutomationInstances::DisbursementStrategies::Lunchlady do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  let(:bill) { create :bill, :manual, amount_in_cents: 10_00, account: }
  let(:goal) { create :goal, account: }
  let(:other_account) { create :account, :individual, :zeta_pay_eligible }
  let(:counterparty) { create :counterparty, creator: user }
  let(:automation) { create :automation, account: }
  let(:instance) do
    create :automation_instance,
           process_on: Date.current,
           automation:,
           automation_rule:
             create(
               :automation_rule,
               :skip_payday_generation,
               automation: create(:automation, account:)
             ),
           disbursements: [
             { amount_in_cents: 10_00, target: bill.bill_reserve, priority: 1 },
             { amount_in_cents: 20_00, target: goal, priority: 2 },
             { amount_in_cents: 30_00, target: other_account, priority: 3 },
             { amount_in_cents: 40_00, target: counterparty, priority: 4 }
           ]
  end
  let(:tx) { create :tran, amount_in_cents: 100_00, account: }
  subject { described_class.new(automation_instance: instance, trigger_tx: tx) }

  before do
    allow_any_instance_of(
      AutomationInstances::DisbursementCalculators::BillRecommendation
    ).to receive(:amount_in_cents).and_return(5_00)
  end

  describe '#disbursement_amounts' do
    context 'tx is the exact amount needed' do
      let(:instance) do
        create :automation_instance,
               process_on: Date.current,
               automation:,
               automation_rule:
                 create(
                   :automation_rule,
                   :skip_payday_generation,
                   automation:
                     create(
                       :automation,
                       amount_in_cents: 40_00,
                       account:
                     )
                 ),
               disbursements: [
                 { amount_in_cents: 40_00, target: counterparty, priority: 1 }
               ]
      end
      let(:tx) { create :tran, amount_in_cents: 40_00, account: }

      it 'disburses the correct amounts' do
        expect(subject.disbursement_amounts).to eq(
          [
            {
              disbursement: instance.automation_disbursements[0],
              requested_amount: 40_00,
              recommended_amount: 40_00,
              fulfillment_status: AutomationDisbursement::FULFILLED,
              priority: 1
            }
          ]
        )
      end
    end

    context 'tx is sufficient' do
      it 'disburses the correct amounts' do
        expect(subject.disbursement_amounts).to eq(
          [
            {
              disbursement: instance.automation_disbursements[0],
              requested_amount: 10_00,
              recommended_amount: 5_00,
              fulfillment_status: AutomationDisbursement::FULFILLED,
              priority: 1
            },
            {
              disbursement: instance.automation_disbursements[1],
              requested_amount: 20_00,
              recommended_amount: 20_00,
              fulfillment_status: AutomationDisbursement::FULFILLED,
              priority: 2
            },
            {
              disbursement: instance.automation_disbursements[2],
              requested_amount: 30_00,
              recommended_amount: 30_00,
              fulfillment_status: AutomationDisbursement::FULFILLED,
              priority: 3
            },
            {
              disbursement: instance.automation_disbursements[3],
              requested_amount: 40_00,
              recommended_amount: 40_00,
              fulfillment_status: AutomationDisbursement::FULFILLED,
              priority: 4
            }
          ]
        )
      end

      it 'doesnt disburse to completed goals' do
        goal.update(completed_at: Time.current, autosave_after_completed: false)
        Timecop.freeze(Date.parse('2023-10-16')) do
          expect(subject.disbursement_amounts).to eq(
            [
              {
                disbursement: instance.automation_disbursements[0],
                requested_amount: 10_00,
                recommended_amount: 5_00,
                fulfillment_status: AutomationDisbursement::FULFILLED,
                priority: 1
              },
              {
                disbursement: instance.automation_disbursements[1],
                requested_amount: 0,
                recommended_amount: 0,
                fulfillment_status: AutomationDisbursement::FULFILLED,
                priority: 2
              },
              {
                disbursement: instance.automation_disbursements[2],
                requested_amount: 30_00,
                recommended_amount: 30_00,
                fulfillment_status: AutomationDisbursement::FULFILLED,
                priority: 3
              },
              {
                disbursement: instance.automation_disbursements[3],
                requested_amount: 40_00,
                recommended_amount: 40_00,
                fulfillment_status: AutomationDisbursement::FULFILLED,
                priority: 4
              }
            ]
          )
        end
      end
    end

    context 'tx is insufficient, fallback to ATS not enabled' do
      let(:tx) { create :tran, amount_in_cents: 50_00, account: }

      it 'disburses the correct amounts' do
        expect(subject.disbursement_amounts).to match_array(
          [
            {
              disbursement: instance.automation_disbursements[0],
              requested_amount: 10_00,
              recommended_amount: 5_00, # determined by BillRecommendation
              fulfillment_status: AutomationDisbursement::FULFILLED,
              priority: 1
            },
            {
              disbursement: instance.automation_disbursements[1],
              requested_amount: 20_00,
              recommended_amount: 20_00,
              fulfillment_status: AutomationDisbursement::FULFILLED,
              priority: 2
            },
            {
              disbursement: instance.automation_disbursements[2],
              requested_amount: 30_00,
              recommended_amount: 25_00,
              fulfillment_status: AutomationDisbursement::PARTIALLY_FULFILLED,
              priority: 3
            },
            {
              disbursement: instance.automation_disbursements[3],
              requested_amount: 40_00,
              recommended_amount: 0,
              fulfillment_status: AutomationDisbursement::ERROR,
              priority: 4
            }
          ]
        )
      end

      it 'notes that fallback was not used' do
        expect(subject.used_fallback?).to be false
      end
    end

    context 'tx is insufficient, fallback to ATS enabled' do
      let(:account) do
        user.accounts.first.tap do |a|
          a.update(last_available_balance: 54_00)
        end
      end
      let(:automation) { create :automation, account:, fallback_to_ats: true }

      let(:tx) { create :tran, amount_in_cents: 50_00, account: }

      it 'disburses the correct amounts' do
        expect(subject.disbursement_amounts).to match(
          [
            {
              disbursement: instance.automation_disbursements[0],
              requested_amount: 10_00,
              recommended_amount: 5_00, # determined by BillRecommendation
              fulfillment_status: AutomationDisbursement::FULFILLED,
              priority: 1
            },
            {
              disbursement: instance.automation_disbursements[1],
              requested_amount: 20_00,
              recommended_amount: 20_00,
              fulfillment_status: AutomationDisbursement::FULFILLED,
              priority: 2
            },
            {
              disbursement: instance.automation_disbursements[2],
              requested_amount: 30_00,
              recommended_amount: 29_00,
              fulfillment_status: AutomationDisbursement::PARTIALLY_FULFILLED,
              priority: 3
            },
            {
              disbursement: instance.automation_disbursements[3],
              requested_amount: 40_00,
              recommended_amount: 0,
              fulfillment_status: AutomationDisbursement::ERROR,
              priority: 4
            }
          ]
        )
      end

      it 'notes that fallback was used' do
        expect(subject.used_fallback?).to be true
      end
    end
  end
end
