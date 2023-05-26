require 'rails_helper'

RSpec.describe PaydayInstances::Upserter do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:paycheck) { create(:paycheck, account: account) }
  let(:cp) { create(:counterparty, :ach, creator: user) }
  let(:goal) { create(:goal, account: account) }
  let(:disbursements) do
    [
      { to_id: cp.id, to_type: 'Counterparty', amount_in_cents: 9999_99 },
      { to_id: goal.id, to_type: 'Goal', amount_in_cents: 10_00 }
    ]
  end
  let!(:paycheck_rule) do
    create(:paycheck_rule, paycheck: paycheck, disbursements: disbursements)
      .tap { |pr| pr.payday_instances.destroy_all }
  end
  subject { described_class.new(paycheck_rule: paycheck_rule) }

  describe 'process' do
    context 'when the next instance doesnt exist' do
      it 'creates the next instance' do
        expect { subject.process }.to change(PaydayInstance, :count).by(1)
        expect(subject.payday_instance.disbursements).to eq []
      end
    end

    context 'when the next instance exists' do
      let!(:payday_instance) do
        create(
          :payday_instance,
          paycheck_rule: paycheck_rule,
          process_on: paycheck.next_predicted_date
        )
      end

      it 'doesnt change the paycheck instance' do
        expect { subject.process }.to_not change(PaydayInstance, :count)
        expect(payday_instance.reload.disbursements).to eq []
      end

      context 'and the instance is canceled' do
        before { payday_instance.update(status: 'canceled') }

        it 'creates the next instance after' do
          expect { subject.process }.to change(PaydayInstance, :count).by(1)
          expect(
            subject.payday_instance.process_on > payday_instance.process_on
          ).to eq true
        end
      end
    end
  end
end
