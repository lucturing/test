require 'rails_helper'

RSpec.describe AutomationInstances::DisbursementStrategies::SmartOrdering do
  let!(:user) { create :user, :with_account }
  let(:account) { user.accounts.first }

  subject { described_class.new(disbursements: fake_disbursements) }

  let(:fake_disbursements) do
    [
      double(
        'AutomationDisbursement 0',
        disbursement_category: AutomationDisbursement::BILL,
        priority: 1,
        target_type: 'BillReserve',
        target:
          instance_double(
            'BillReserve',
            bill: instance_double('Bill', next_unpaid_due_date: 1.day.from_now)
          )
      ),
      double(
        'AutomationDisbursement 1',
        disbursement_category: AutomationDisbursement::BILL,
        priority: 1,
        target_type: 'BillReserve',
        target:
          instance_double(
            'BillReserve',
            bill: instance_double('Bill', next_unpaid_due_date: Date.current)
          )
      ),
      double(
        'AutomationDisbursement 2',
        disbursement_category: AutomationDisbursement::GOAL,
        priority: 2,
        target_type: 'Goal',
        target: instance_double('Goal')
      ),
      double(
        'AutomationDisbursement 3',
        disbursement_category: AutomationDisbursement::OTHER_ACCOUNT,
        priority: 3,
        target_type: 'Account',
        target: instance_double('Account')
      ),
      double(
        'AutomationDisbursement 4',
        disbursement_category: AutomationDisbursement::BILL,
        priority: 4,
        target_type: 'BillReserve',
        target:
          instance_double(
            'BillReserve',
            bill: instance_double('Bill', next_unpaid_due_date: 2.days.from_now)
          )
      ),
      double(
        'AutomationDisbursement 5',
        disbursement_category: AutomationDisbursement::GOAL,
        priority: 5,
        target_type: 'Goal',
        target: instance_double('Goal')
      ),
      double(
        'AutomationDisbursement 6',
        disbursement_category: AutomationDisbursement::OTHER_ACCOUNT,
        priority: 6,
        target_type: 'Counterparty',
        target: instance_double('Counterparty')
      )
    ]
  end

  it 'orders the disbursements correctly' do
    expect(subject.ordered_disbursements).to eq(
      [
        fake_disbursements[1],
        fake_disbursements[0],
        fake_disbursements[4],
        fake_disbursements[2],
        fake_disbursements[5],
        fake_disbursements[3],
        fake_disbursements[6]
      ]
    )
  end
end
