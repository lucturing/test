require 'rails_helper'

RSpec.describe Predictive::PaydayInstance do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  let(:bill_reserve) { create :bill_reserve, account: account }
  let(:counterparty) { create :counterparty, creator: user }
  let(:other_account) { create :account, owners: [user] }
  let!(:paycheck) do
    create :paycheck, account: account, amount_in_cents: 1000_00
  end
  let(:rule) do
    create :paycheck_rule,
           paycheck: paycheck,
           disbursements: [
             {
               'amount_in_cents' => 25,
               :to_id => bill_reserve.id,
               :to_type => 'BillReserve'
             },
             {
               'amount_in_cents' => 75,
               :to_id => counterparty.id,
               :to_type => 'Counterparty'
             },
             {
               'amount_in_cents' => 100,
               :to_id => other_account.id,
               :to_type => 'Account'
             }
           ]
  end
  let!(:payday) do
    rule.payday_instances.new(
      process_on: Date.current,
      disbursements: rule.disbursements,
      paycheck: paycheck
    )
  end

  subject { described_class.new(payday: payday) }

  describe '#process' do
    it 'generates a predictive item' do
      expect { payday.save }.to change { PredictionItem.count }.by(1)
    end

    it 'creates possible transactions for external transfers & the payday' do
      expect { payday.save }.to change { PossibleTran.count }.by(3)
    end

    context 'when a predictive item already exists' do
      before { payday.save }

      it 'updates the existing predictive item' do
        expect { paycheck.update(amount_in_cents: 999_99) }.to change {
            payday.prediction_item.reload.amount_in_cents
          }
          .from(1000_00)
          .to(999_99)
      end

      context 'when the parent paycheck rule is modified' do
        it 'updates the existing possible transactions' do
          # payday disbursements must be nil to fall back to the rule
          payday.update(disbursements: [])
          expect {
            rule.update(
              disbursements: [
                {
                  amount_in_cents: 99,
                  to_id: counterparty.id,
                  to_type: 'Counterparty'
                }
              ]
            )
          }.to change {
              payday.prediction_item.possible_trans.not_expired.reload
            }
            .from(
              a_collection_containing_exactly(
                have_attributes(
                  amount_in_cents: 1000_00,
                  name: paycheck.name,
                  occurred_at: payday.process_on,
                  expired_at: nil
                ),
                have_attributes(
                  amount_in_cents: -75,
                  name:
                    Namers::Transfers::Ach.new(
                      transfer: OpenStruct.new(to: counterparty)
                    ).predictive_name,
                  occurred_at: payday.process_on,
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
                  occurred_at: payday.process_on,
                  expired_at: nil
                )
              )
            )
            .to(
              a_collection_containing_exactly(
                have_attributes(
                  amount_in_cents: 1000_00,
                  name: paycheck.name,
                  occurred_at: payday.process_on,
                  expired_at: nil
                ),
                have_attributes(
                  amount_in_cents: -99,
                  name:
                    Namers::Transfers::Ach.new(
                      transfer: OpenStruct.new(to: counterparty)
                    ).predictive_name,
                  occurred_at: payday.process_on,
                  expired_at: nil
                )
              )
            )
        end
      end

      context 'when the predictive item source has been processed' do
        it 'archives existing possible transactions' do
          expect { payday.update(processed_at: Time.current) }.to change {
              payday.prediction_item.possible_trans.not_expired.count
            }
            .from(3)
            .to(0)
        end
      end

      it 'updates or creates existing possible transactions' do
        payday.update(
          disbursements: [
            {
              'amount_in_cents' => 100,
              :to_id => bill_reserve.id,
              :to_type => 'BillReserve'
            }
          ]
        )

        expect { payday.update(disbursements: rule.disbursements) }.to change {
            payday.prediction_item.possible_trans.not_expired.reload
          }
          .from(
            [
              have_attributes(
                amount_in_cents: 1000_00,
                name: paycheck.name,
                occurred_at: payday.process_on,
                expired_at: nil
              )
            ]
          )
          .to(
            a_collection_containing_exactly(
              have_attributes(
                amount_in_cents: 1000_00,
                name: paycheck.name,
                occurred_at: payday.process_on,
                expired_at: nil
              ),
              have_attributes(
                amount_in_cents: -75,
                name:
                  Namers::Transfers::Ach.new(
                    transfer: OpenStruct.new(to: counterparty)
                  ).predictive_name,
                occurred_at: payday.process_on,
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
                occurred_at: payday.process_on,
                expired_at: nil
              )
            )
          )
      end
    end
  end
end
