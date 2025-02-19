require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::DeleteBill do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:bill) do
    create(:bill, account:, creator: user, starts_on: Date.current)
  end

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an error response' do
      expect(subject.resolve(id: bill.id)).to eq OpenStruct.new(
        bill: nil,
        errors: [{ path: %w[attributes user], message: 'must be signed in' }]
      )
    end
  end

  context 'with valid arguments' do
    it 'marks the bill deleted and cancels any bill payments' do
      expect(bill.bill_payments.where(canceled_at: nil).count).to eq 1
      expect(bill.deleted_at).to eq nil
      resp = subject.resolve(id: bill.id)
      expect(resp.errors).to eq []
      expect(resp.bill.deleted_at).to_not eq nil
      expect(resp.bill.deleter).to eq user
      expect(
        bill.reload.bill_payments.where.not(canceled_at: nil).count
      ).to eq 1
    end

    context 'flex bill is targeted by a payday automation' do
      let(:flex_bill) do
        create(:bill, reserve_mode: 'manual', account:, creator: user)
      end
      let(:reserve) { flex_bill.bill_reserve }
      let(:automation) do
        create(
          :automation,
          account: user.accounts.first,
          amount_in_cents: 1000,
          creator: user
        )
      end
      let(:rule) do
        create(
          :automation_rule,
          :skip_payday_generation,
          automation:,
          disbursements: [{ target: reserve, amount_in_cents: 1000 }]
        )
      end

      let!(:automation_instance) do
        create(
          :automation_instance,
          process_on: 2.days.from_now,
          disbursements: [{ target: reserve, amount_in_cents: 1000 }],
          automation:,
          automation_rule: rule
        )
      end

      let!(:historical_payday_instance) do
        create(
          :automation_instance,
          :historical,
          process_on: 2.days.ago,
          disbursements: [{ target: reserve, amount_in_cents: 1000 }],
          automation:,
          automation_rule: rule
        )
      end

      it 'removes the reserve from the automation rule' do
        expect { subject.resolve(id: flex_bill.id) }
          .to(
            change do
              rule.reload.automation_disbursements.count
            end
          .from(1)
          .to(0)
          )
      end

      context 'if that was the only disbursement for the rule' do
        it 'deactivates the automation' do
          expect { subject.resolve(id: flex_bill.id) }
            .to(
              change do
                automation.reload.active?
              end
            .from(true)
            .to(false)
            )
        end
      end

      context 'if that was not the only disbursement for the rule' do
        let(:rule) do
          create(
            :automation_rule,
            :skip_payday_generation,
            automation:,
            disbursements: [
              { target: reserve, amount_in_cents: 1000 },
              {
                target: create(:goal, account:, creator: user),
                amount_in_cents: 1000
              }
            ]
          )
        end
        it 'does not deactivate the automation' do
          expect { subject.resolve(id: flex_bill.id) }.to_not(
            change { automation.reload.active? }.from(true)
          )
        end
      end

      it 'removes the reserve from the payday instance' do
        expect { subject.resolve(id: flex_bill.id) }
          .to(
            change do
              automation_instance.reload.automation_disbursements.count
            end
          .from(1)
          .to(0)
          )
      end

      it 'does not remove the reserve from the historical payday instance' do
        expect { subject.resolve(id: flex_bill.id) }.to_not(
          change do
            historical_payday_instance.reload.automation_disbursements.count
          end.from(
            1
          )
        )
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation deleteBill($input: DeleteBillInput!) {
          deleteBill(input: $input) {
            bill {
              id
              deletedAt
            }
            errors {
              path
              message
            }
          }
        }
    GRAPHQL

    context 'bill type' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              id: bill.id
            }
          },
          context: {
            current_user: user
          }
        )
      end

      it 'should return the expected response' do
        expect(response.data['errors']).to eq nil
        expect(response.data['deleteBill']['bill']['id']).to eq bill.id.to_s
        expect(response.data['deleteBill']['bill']['deletedAt']).to_not eq nil
      end
    end
  end
end
