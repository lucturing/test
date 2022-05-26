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
      source: posted,
      account: account,
      creator: user,
      starts_on: Date.current
    )
  end
  let(:card) { create(:card, user: user, account: account) }
  let!(:pending) { create(:pending_tran, account: account) }
  let!(:posted) do
    create(
      :posted_tran,
      account: account,
      owner: user,
      merchant_location: "Your Mom's House",
      card: card
    )
  end
  let!(:other_user_account) { create(:account) }
  let!(:other_user) { other_user_account.users.first }
  let!(:other_posted) { create(:posted_tran, account: other_user_account) }
  let(:goal) do
    obj = create(:goal, creator: user, account: account)
    obj.ledger_items.create(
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

  describe 'pagination' do
    let!(:todays_txs) do
      4.times.map do |n|
        create :posted_tran,
               account: account,
               display_date: Date.current,
               created_at: n.days.ago
      end
    end
    let!(:yesterdays_txs) do
      10.times.map do |n|
        create :posted_tran,
               account: account,
               display_date: 1.day.ago,
               created_at: 10.days.ago - (n + 1).minutes
      end
    end
    let!(:older_txs) do
      2.times.map do |n|
        create :posted_tran,
               account: account,
               display_date: 2.days.ago,
               created_at: 2.days.ago - (n + 1).minutes
      end
    end

    before { [pending, posted, goal_assigned_tx].map(&:destroy!) }

    context 'filtering by my account ID' do
      it 'returns only TXes from that account' do
        expect(
          subject.resolve(account_id: account.id).map(&:id)
        ).to contain_exactly(
          *todays_txs.map(&:id),
          *yesterdays_txs.map(&:id),
          *older_txs.map(&:id)
        )
      end
    end

    context 'filtering by someone elses account ID' do
      it 'returns NUFFIN' do
        expect(
          subject.resolve(account_id: other_user_account.id).map(&:id)
        ).to be_empty
      end
    end

    context 'filtering by nonexistent account ID' do
      it 'returns NUFFIN' do
        expect(
          subject.resolve(account_id: ::Account.last.id + 10).map(&:id)
        ).to be_empty
      end
    end

    context 'without per_page' do
      it 'returns all results' do
        expect(subject.resolve.map(&:id)).to contain_exactly(
          *todays_txs.map(&:id),
          *yesterdays_txs.map(&:id),
          *older_txs.map(&:id)
        )
      end
    end

    context 'with per_page' do
      it 'starts at the most recent transaction' do
        expect(subject.resolve(per_page: 5).map(&:id)).to eq(
          [
            todays_txs.first.id,
            todays_txs.second.id,
            todays_txs.third.id,
            todays_txs.fourth.id,
            yesterdays_txs.first.id
          ]
        )
      end

      it 'starts after the specified transaction if ID provided' do
        expect(
          subject
            .resolve(per_page: 5, starting_after_id: yesterdays_txs.first.id)
            .map(&:id)
        ).to eq(
          [
            yesterdays_txs[1].id,
            yesterdays_txs[2].id,
            yesterdays_txs[3].id,
            yesterdays_txs[4].id,
            yesterdays_txs[5].id
          ]
        )

        expect(
          subject
            .resolve(per_page: 5, starting_after_id: yesterdays_txs[5].id)
            .map(&:id)
        ).to eq(
          [
            yesterdays_txs[6].id,
            yesterdays_txs[7].id,
            yesterdays_txs[8].id,
            yesterdays_txs[9].id,
            older_txs[0].id
          ]
        )

        expect(
          subject
            .resolve(per_page: 5, starting_after_id: older_txs[0].id)
            .map(&:id)
        ).to eq([older_txs[1].id])
      end
    end

    context 'with include_all_pendings' do
      # located b/c brett on 5/26 has pendings from 5/21 but there are 32
      # transactions between, causing the rest of the pendings to be on page 2
      # in the UI which is problematic
      it 'includes all pendings and posteds' do
        pending = create(:pending_tran, account: account)
        pending2 = create(:pending_tran, account: account)
        pending3 =
          create(:pending_tran, account: account, display_date: 1.month.ago)
        pending4 =
          create(:pending_tran, account: account, display_date: 3.weeks.ago)
        got = subject.resolve(per_page: 5, include_all_pendings: true)
        expected = [
          pending2.id,
          pending.id,
          todays_txs.first.id,
          todays_txs.second.id,
          todays_txs.third.id,
          pending4.id,
          pending3.id
        ]

        expect(got.map(&:id)).to eq(expected)
      end
    end
  end

  describe 'integration' do
    let(:query_type) { 'transactions' }
    let(:query_string) { <<-GRAPHQL }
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
            owner { id }
            cardEvents { id }
            card { id }
            supportConversation { id }
            merchantLocation
            statusTimeline {
              description
              timestamp
            }
          }
        }
      GRAPHQL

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
        expect(t.merchantLocation).to eq "Your Mom's House"
        expect(t.card['id']).to eq card.id.to_s
        expect(t.supportConversation).to be nil
        expect(t.ownership).to eq 'personal'
        expect(t.pending).to eq false
        expect(t.transfer).to eq nil
        expect(t.transferCompletionEstimate).to eq nil
        expect(t.checkDepositCompletionEstimate).to eq nil
        expect(t.billPayment).to_not eq nil
        expect(t.originatedBills[0]['id']).to eq bill.id.to_s
        expect(t.sourceType).to eq 'BillPayment'
        expect(t.sourceId).to_not eq nil
        expect(t.recurringTransferFrequency).to eq nil
        expect(t.owner['id']).to eq user.id.to_s
        expect(t.statusTimeline).to eq [
             {
               'description' => 'Transaction posted',
               'timestamp' => posted.occurred_at.iso8601
             }
           ]
      end
    end
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve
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
            Transfers::Handlers::InternalBook.new(transfer: xfer).create_trans
            expect(xfer.trans.pluck(:account_id).uniq).to eq [account.id]
            resolved_ids = subject.resolve(from: 1.week.ago).map(&:id)
            xfer
              .trans
              .map(&:id)
              .map { |id| expect(resolved_ids.include?(id)).to eq false }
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
            Transfers::Handlers::InternalBook.new(transfer: xfer).create_trans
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
            Transfers::Handlers::InternalBook.new(transfer: xfer).create_trans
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
