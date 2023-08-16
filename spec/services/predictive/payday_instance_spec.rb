require 'rails_helper'

RSpec.describe Predictive::AutomationInstance do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  let(:bill_reserve) { create :bill_reserve, account: account }
  let(:counterparty) { create :counterparty, creator: user }
  let(:other_account) { create :account, owners: [user] }
  let!(:automation) do
    create :automation, account: account, amount_in_cents: 1000_00
  end
  let(:rule) do
    create(:automation_rule, automation: automation).tap do |pr|
      pr.automation_disbursements.create(
        target: counterparty,
        amount_in_cents: 75
      )
      pr.automation_disbursements.create(
        target: bill_reserve,
        amount_in_cents: 25
      )
      pr.automation_disbursements.create(
        target: other_account,
        amount_in_cents: 100
      )
    end
  end
  let!(:automation_instance) do
    rule.automation_instances.new(
      process_on: Date.current,
      automation: automation
    )
  end

  subject { described_class.new(automation_instance: automation_instance) }

  describe '#process' do
    it 'generates a predictive item' do
      expect { automation_instance.save }.to change { PredictionItem.count }.by(
        1
      )
    end

    it 'creates possible transactions for external transfers & the automation_instance' do
      expect { automation_instance.save }.to change { PossibleTran.count }.by(3)
    end

    context 'when a predictive item already exists' do
      before { automation_instance.save }

      it 'updates the existing predictive item' do
        expect { automation.update(amount_in_cents: 999_99) }.to change {
            automation_instance.prediction_item.reload.amount_in_cents
          }
          .from(1000_00)
          .to(999_99)
      end

      context 'when the parent automation rule is modified' do
        let(:rule) { create(:automation_rule, automation: automation) }

        it 'updates the existing possible transactions' do
          expect {
            rule.automation_disbursements.create(
              target: counterparty,
              amount_in_cents: 99
            )
          }.to change {
              automation_instance
                .prediction_item
                .possible_trans
                .not_expired
                .reload
            }
            .from(
              a_collection_containing_exactly(
                have_attributes(
                  amount_in_cents: 1000_00,
                  name: automation.name,
                  occurred_at: automation_instance.process_on,
                  expired_at: nil
                )
              )
            )
            .to(
              a_collection_containing_exactly(
                have_attributes(
                  amount_in_cents: 1000_00,
                  name: automation.name,
                  occurred_at: automation_instance.process_on,
                  expired_at: nil
                ),
                have_attributes(
                  amount_in_cents: -99,
                  name:
                    Namers::Transfers::Ach.new(
                      transfer: OpenStruct.new(to: counterparty)
                    ).predictive_name,
                  occurred_at: automation_instance.process_on,
                  expired_at: nil
                )
              )
            )
        end
      end

      context 'when the predictive item source has been processed' do
        it 'archives existing possible transactions' do
          expect {
            automation_instance.update(processed_at: Time.current)
          }.to change {
              automation_instance
                .prediction_item
                .possible_trans
                .not_expired
                .count
            }
            .from(3)
            .to(0)
        end
      end

      it 'updates or creates existing possible transactions' do
        automation_instance.automation_disbursements.create(
          target: bill_reserve,
          amount_in_cents: 100
        )

        expect {
          automation_instance.automation_disbursements.destroy_all
        }.to change {
            automation_instance
              .prediction_item
              .possible_trans
              .not_expired
              .reload
          }
          .from(
            [
              have_attributes(
                amount_in_cents: 1000_00,
                name: automation.name,
                occurred_at: automation_instance.process_on,
                expired_at: nil
              )
            ]
          )
          .to(
            a_collection_containing_exactly(
              have_attributes(
                amount_in_cents: 1000_00,
                name: automation.name,
                occurred_at: automation_instance.process_on,
                expired_at: nil
              ),
              have_attributes(
                amount_in_cents: -75,
                name:
                  Namers::Transfers::Ach.new(
                    transfer: OpenStruct.new(to: counterparty)
                  ).predictive_name,
                occurred_at: automation_instance.process_on,
                expired_at: nil
              ),
              have_attributes(
                amount_in_cents: -100,
                name:
                  Namers::Transfers::Book.new(
                    transfer:
                      OpenStruct.new(
                        to_account: other_account,
                        amount_in_cents: 100
                      )
                  ).predictive_name,
                occurred_at: automation_instance.process_on,
                expired_at: nil
              )
            )
          )
      end
    end
  end
end
