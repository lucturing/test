require 'rails_helper'

RSpec.describe AutomationInstances::Upserter do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:automation) { create(:automation, account: account) }
  let(:cp) { create(:counterparty, :ach, creator: user) }
  let(:goal) { create(:goal, account: account) }

  let!(:automation_rule) do
    create(:automation_rule, automation: automation).tap do |pr|
      pr.automation_instances.destroy_all
      pr.automation_disbursements.create(target: cp, amount_in_cents: 9999_99)
      pr.automation_disbursements.create(target: goal, amount_in_cents: 10_00)
    end
  end
  subject { described_class.new(automation_rule: automation_rule) }

  describe 'process' do
    context 'when the next instance doesnt exist' do
      it 'creates the next instance' do
        expect { subject.process }.to change(AutomationInstance, :count).by(1)
        expect(subject.automation_instance.disbursements).to eq []
      end

      context 'when the automation runs only on business days and the first date is a weekend' do
        let(:a_thursday) { Date.parse('2024-02-22') }
        let(:a_friday) { Date.parse('2024-02-23') }
        let(:a_sunday) { Date.parse('2024-02-25') }
        let(:automation) do
          create(
            :automation,
            account: account,
            starts_on: a_sunday,
            frequency: 'monthly',
            day_one: a_sunday.day
          )
        end

        it 'creates the next instance on the previous business day if available' do
          Timecop.freeze(a_thursday) do
            expect { subject.process }.to(
              change(AutomationInstance, :count).by(1)
            )
            expect(subject.automation_instance.process_on).to eq a_friday
          end
        end
      end
    end

    context 'when the next instance exists' do
      let!(:automation_instance) do
        create(
          :automation_instance,
          automation_rule: automation_rule,
          process_on: automation.next_predicted_date
        )
      end

      it 'doesnt change the automation instance' do
        expect { subject.process }.to_not change(AutomationInstance, :count)
        expect(automation_instance.reload.disbursements).to eq []
      end

      context 'and the instance is canceled' do
        before { automation_instance.update(status: 'canceled') }

        it 'creates the next instance after' do
          expect { subject.process }.to change(AutomationInstance, :count).by(1)
          expect(
            subject.automation_instance.process_on >
              automation_instance.process_on
          ).to eq true
        end
      end
    end
  end
end
