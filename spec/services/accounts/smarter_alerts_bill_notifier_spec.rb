require 'rails_helper'

RSpec.describe Accounts::SmarterAlertsBillNotifier do
  let!(:account) { create(:account) }
  let(:subject) { described_class.new(account: account) }
  let!(:feature) { create(:team_feature, name: TeamFeature::SMARTER_ALERTS) }

  describe '#notify' do
    let(:eligible_bill) do
      create(
        :bill,
        :skip_payment_creation,
        reserve_mode: 'manual',
        account: account
      )
    end
    let!(:eligible_bp) do
      create(:bill_payment, due_date: 5.days.from_now, bill: eligible_bill)
    end
    let(:ineligible_bill) do
      create(
        :bill,
        :skip_payment_creation,
        reserve_mode: 'manual',
        account: account
      )
    end
    let!(:ineligible_bp) do
      create(:bill_payment, due_date: 6.days.from_now, bill: ineligible_bill)
    end

    before do
      allow_any_instance_of(User).to receive(:team_member?).and_return(true)
    end

    context 'smarter alerts is disabled' do
      it 'does not create an activity event' do
        expect { subject.notify }.to_not change(ActivityEvent, :count)
      end
    end

    context 'smarter alerts is enabled' do
      before { account.team.enable_feature(TeamFeature::SMARTER_ALERTS) }

      it 'creates an activity event for the zeta team members on the account' do
        expect { subject.notify }.to change { ActivityEvent.count }.by(
          account.owners.count
        )
      end
    end
  end
end
