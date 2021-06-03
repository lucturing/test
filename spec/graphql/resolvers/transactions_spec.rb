require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Transactions do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: account.users.last)
  end
  let!(:bill) do
    create(
      :bill,
      source: posted, account: account, creator: user, starts_on: Date.today
    )
  end
  let!(:pending) { create(:pending_tran, account: account) }
  let!(:posted) { create(:posted_tran, account: account) }
  let!(:other_user_account) { create(:account) }
  let!(:other_user) { other_user_account.users.first }
  let!(:other_posted) { create(:posted_tran, account: other_user_account) }
  let(:goal) do
    obj =
      create(:goal, account: account, creator: user, user_ids: account.user_ids)
    obj.goal_ledger_items.create(
      source: account,
      credit_amount_in_cents: 10_000,
      ending_balance_in_cents: 10_000
    )
    obj
  end
  let!(:goal_assigned_tx) do
    obj = create(:tran, account: account, amount_in_cents: -500)
    adj = Transactions::GoalAdjuster.new(tx: obj, goal: goal)
    adj.apply
    expect(adj.errors).to eq []
    obj.reload
    expect(obj.goal_id).to eq goal.id
    obj
  end

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe 'integration' do
    let(:query_type) { 'transactions' }
    let(:query_string) do
      <<-GRAPHQL
        query transactions {
          transactions {
            id
            account {
              id
            }
            amountInCents
            appliedRules {
              id
            }
            billPayment {
              id
            }
            categoryName
            category {
              id
              name
            }
            comments {
              body
            }
            displayDate
            description
            goal {
              id
            }
            merchantHoldExpiresAt
            name
            occurredAt
            originatedBills {
              id
            }
            ownership
            pending
            transfer {
              id
            }
            transferCompletionEstimate
            checkDepositCompletionEstimate
            sourceId
            sourceType
          }
        }
      GRAPHQL
    end

    context 'transaction type' do
      let(:response) { query(query_string, variables: {}, context: context) }
      before { pending.destroy }

      it 'should return the expected response' do
        t =
          OpenStruct.new(
            response.data['transactions'].sort_by { |tx| tx['id'].to_i }.first
          )
        expect(t.id).to eq posted.id.to_s
        expect(t.account).to eq({ 'id' => account.id.to_s })
        expect(t.amountInCents).to eq posted.amount_in_cents
        expect(t.appliedRules).to eq []
        expect(t.categoryName).to eq 'other expense'
        expect(t.category).to eq(
          {
            'id' => user.categories.find_by(name: 'other expense').id.to_s,
            'name' => 'other expense'
          }
        )
        expect(t.comments).to eq []
        expect(t.displayDate).to eq posted.display_date&.iso8601
        expect(t.description).to eq posted.description
        expect(t.goal).to eq nil
        expect(t.merchantHoldExpiresAt).to eq nil
        expect(t.name).to eq posted.name
        expect(t.occurredAt).to eq posted.occurred_at.to_date.iso8601
        expect(t.ownership).to eq posted.ownership
        expect(t.pending).to eq false
        expect(t.transfer).to eq nil
        expect(t.transferCompletionEstimate).to eq nil
        expect(t.checkDepositCompletionEstimate).to eq nil
        expect(t.billPayment).to_not eq nil
        expect(t.originatedBills[0]['id']).to eq bill.id.to_s
        expect(t.sourceType).to eq 'BillPayment'
        expect(t.sourceId).to_not eq nil
      end
    end
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
            .count
        ).to eq 0
      end
    end

    context 'with an authenticated user' do
      it 'returns all transactions a user has' do
        expect(subject.resolve.map(&:id)).to match_array [
                      posted.id,
                      pending.id,
                      goal_assigned_tx.id
                    ]
      end

      it 'returns all pending transactions a user has when specified' do
        expect(subject.resolve(status: 'pending').map(&:id)).to eq [pending.id]
      end

      it 'returns all posted transactions a user has when specified' do
        expect(subject.resolve(status: 'posted').map(&:id)).to match_array [
                      posted.id,
                      goal_assigned_tx.id
                    ]
      end

      context 'with several days of transactions' do
        before do
          @one_week_ago =
            Timecop.freeze(1.week.ago) do
              create(:posted_tran, account: account)
            end
          @two_weeks_ago =
            Timecop.freeze(2.weeks.ago) do
              create(:posted_tran, account: account)
            end
        end

        it 'returns all expected transactions when date range matches' do
          transactions = subject.resolve(from: 1.month.ago.strftime('%Y-%m-%d'))
          expect(transactions.map(&:id)).to match_array [
                        pending.id,
                        posted.id,
                        @one_week_ago.id,
                        @two_weeks_ago.id,
                        goal_assigned_tx.id
                      ]
        end

        it 'returns specific transactions in a date from-based date range' do
          transactions =
            subject.resolve(from: (1.week.ago - 1.day).strftime('%Y-%m-%d'))
          expect(transactions.map(&:id)).to match_array [
                        pending.id,
                        posted.id,
                        @one_week_ago.id,
                        goal_assigned_tx.id
                      ]
        end

        it 'returns a specific set of transaction in a from and to based range' do
          transactions =
            subject.resolve(
              from: 1.month.ago.strftime('%Y-%m-%d'),
              to: 1.week.ago.strftime('%Y-%m-%d')
            )
          expect(transactions.map(&:id)).to match_array [
                        @one_week_ago.id,
                        @two_weeks_ago.id
                      ]
        end

        context 'for checking filter' do
          it 'doenst include transactions from goal to goal book transfers' do
            xfer =
              create(
                :transfer,
                from:
                  create(
                    :goal,
                    account: account,
                    creator: user,
                    user_ids: account.user_ids,
                    nickname: 'Cave'
                  ),
                to:
                  create(
                    :goal,
                    account: account,
                    creator: user,
                    user_ids: account.user_ids,
                    nickname: 'House'
                  ),
                creator: user,
                amount_in_cents: 10_000
              )
            Transfers::Handlers::Book.new(transfer: xfer).create_trans
            expect(xfer.trans.pluck(:account_id).uniq).to eq [account.id]
            resolved_ids = subject.resolve(from: 1.week.ago).map(&:id)
            xfer.trans.map(&:id).map do |id|
              expect(resolved_ids.include?(id)).to eq false
            end
          end

          it 'includes the expected transaction from goal to account book transfers' do
            xfer =
              create(
                :transfer,
                from:
                  create(
                    :goal,
                    account: account,
                    creator: user,
                    user_ids: account.user_ids,
                    nickname: 'Cave'
                  ),
                to: account,
                creator: user,
                amount_in_cents: 10_000
              )
            Transfers::Handlers::Book.new(transfer: xfer).create_trans
            expect(xfer.trans.pluck(:account_id).uniq).to eq [account.id]
            resolved_ids = subject.resolve(from: 1.week.ago).map(&:id)
            xfer.trans.map do |trans|
              if trans.code == 'book' && !trans.goal_id &&
                   trans.amount_in_cents > 0
                expect(resolved_ids.include?(trans.id)).to eq true
              else
                expect(resolved_ids.include?(trans.id)).to eq false
              end
            end
          end

          it 'includes the expected transaction from an to account book transfers' do
            xfer =
              create(
                :transfer,
                from: account,
                to:
                  create(
                    :goal,
                    account: account,
                    creator: user,
                    user_ids: account.user_ids,
                    nickname: 'Cave'
                  ),
                creator: user,
                amount_in_cents: 10_000
              )
            Transfers::Handlers::Book.new(transfer: xfer).create_trans
            expect(xfer.trans.pluck(:account_id).uniq).to eq [account.id]
            resolved_ids = subject.resolve(from: 1.week.ago).map(&:id)
            xfer.trans.map do |trans|
              if trans.code == 'book' && !trans.goal_id &&
                   trans.amount_in_cents < 0
                expect(resolved_ids.include?(trans.id)).to eq true
              else
                expect(resolved_ids.include?(trans.id)).to eq false
              end
            end
          end
        end
      end
    end
  end
end
