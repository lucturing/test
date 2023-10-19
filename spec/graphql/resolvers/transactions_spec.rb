require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Transactions do
  let_it_be(:account, reload: true) { create(:account) }
  let_it_be(:user, reload: true) { account.users.first }
  let_it_be(:relationship) do
    Relationship.create_couple(user: user, partner: account.users.last)
  end
  let_it_be(:card) { create(:card, user: user, account: account) }

  let_it_be(:other_user_account) { create(:account) }
  let_it_be(:other_user) { other_user_account.users.first }

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'with pending and tagged txes' do
      let_it_be(:posted, reload: true) do
        create(
          :posted_tran,
          account: account,
          owner: user,
          merchant_location: "Your Mom's House",
          card: card
        )
      end

      let_it_be(:bill, reload: true) do
        create(
          :bill,
          source: posted,
          account: account,
          creator: user,
          day_one: Date.tomorrow.day,
          starts_on: Date.current
        )
      end

      let_it_be(:pending, reload: true) do
        create(:pending_tran, account: account)
      end
      let_it_be(:goal) do
        create(:goal, creator: user, account: account).tap do |obj|
          obj.ledger_items.create(
            source: posted,
            credit_amount_in_cents: 10_000,
            ending_balance_in_cents: 10_000
          )
        end
      end
      let_it_be(:goal_assigned_tx, reload: true) do
        obj = create(:tran, account: account, amount_in_cents: -500)
        adj = Transactions::SubaccountAdjuster.new(tx: obj, subaccount: goal)
        adj.apply
        expect(adj.errors).to eq []
        obj.reload
        expect(obj.goal_id).to eq goal.id
        obj
      end
      let_it_be(:bill_reserve) do
        create(:bill_reserve, creator: user, account: account).tap do |obj|
          obj.ledger_items.create(
            source: pending,
            credit_amount_in_cents: 10_000,
            ending_balance_in_cents: 10_000
          )
        end
      end
      let_it_be(:bill_reserve_assigned_tx, reload: true) do
        obj = create(:tran, account: account, amount_in_cents: -500)
        adj =
          Transactions::SubaccountAdjuster.new(
            tx: obj,
            subaccount: bill_reserve
          )
        adj.apply
        expect(adj.errors).to eq []
        obj.reload
        expect(obj.subaccount_id).to eq bill_reserve.id
        obj
      end
      let_it_be(:other_posted, reload: true) do
        create(:posted_tran, account: other_user_account)
      end

      describe 'filtered by goal ID' do
        it 'returns only TXes associated with that goal' do
          expect(
            subject.resolve(account_id: account.id, goal_id: goal.id).map(&:id)
          ).to contain_exactly(goal_assigned_tx.id)
        end
      end

      describe 'filtered by subaccount ID' do
        it 'returns only TXes associated with that subaccount' do
          expect(
            subject
              .resolve(account_id: account.id, subaccount_id: bill_reserve.id)
              .map(&:id)
          ).to contain_exactly(bill_reserve_assigned_tx.id)
        end
      end

      describe 'filtered by card ID' do
        it 'returns only TXes associated with that card' do
          expect(
            subject.resolve(account_id: account.id, card_id: card.id).map(&:id)
          ).to contain_exactly(posted.id)
        end
      end
    end

    describe 'pagination' do
      let_it_be(:todays_txs, reload: true) do
        4.times.map do |n|
          create :posted_tran,
                 account: account,
                 display_date: Date.current,
                 created_at: n.days.ago
        end
      end
      let_it_be(:yesterdays_txs, reload: true) do
        10.times.map do |n|
          create :posted_tran,
                 account: account,
                 display_date: 1.day.ago,
                 created_at: 10.days.ago - (n + 1).minutes
        end
      end
      let_it_be(:older_txs, reload: true) do
        2.times.map do |n|
          create :posted_tran,
                 account: account,
                 display_date: 2.days.ago,
                 created_at: 2.days.ago - (n + 1).minutes
        end
      end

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

      context 'with a payday instance rollup' do
        let_it_be(:account) { create(:account, :with_limits) }
        let_it_be(:user) { account.users.first }
        let_it_be(:automation) { create(:automation, account: account) }
        let_it_be(:goal) { create(:goal, account: account) }
        let_it_be(:goal2) { create(:goal, account: account) }
        let_it_be(:disbursements) do
          [
            { to_id: goal.id, to_type: 'Goal', amount_in_cents: 12_00 },
            { to_id: goal2.id, to_type: 'Goal', amount_in_cents: 8_00 }
          ]
        end
        let_it_be(:automation_rule) do
          create(:automation_rule, automation: automation).tap do |pr|
            pr.automation_disbursements.create(
              target: goal,
              amount_in_cents: 12_00
            )
            pr.automation_disbursements.create(
              target: goal2,
              amount_in_cents: 8_00
            )
          end
        end

        let_it_be(:automation_instance) do
          automation_rule.automation_instances.last
        end
        let_it_be(:posted) do
          create(
            :posted_tran,
            account: account,
            owner: user,
            name: "Your Mom's House"
          )
        end
        before do
          account.update!(current_balance: 200_00, available_balance: 200_00)
          automation_instance.process(async: false)
          expect(automation_instance.trans.count).to eq 3
        end

        it 'returns the rollup with expected values' do
          r = subject.resolve(per_page: 5, account_id: account.id)
          expect(r.count).to eq 2
          expect(r.map { |r| [r.name, r.rollup] }).to match_array(
            [["Your Mom's House", false], ['My Paycheck automation', true]]
          )
        end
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
            directDeposit
            displayDate
            description
            goal {
              id
            }
            subaccount {
              ...on Goal {
                id
              }
              ...on BillReserve {
                id
              }
            }
            merchantHoldExpiresAt
            name
            occurredAt
            originatedBills {
              id
            }
            ownership
            pending
            rollup
            transfer {
              id
            }
            transferCompletionEstimate
            transactionType
            ownership
            ownerAvatarUrl
            recurringTransferFrequency
            checkDepositCompletionEstimate
            sourceId
            sourceType
            owner { id }
            cardEvents { id }
            card { id }
            supportConversation { id }
            merchantLocation
            via {
              name
              id
              type
              userHasAccess
            }
            statusTimeline {
              description
              timestamp
            }
          }
        }
      GRAPHQL

    context 'transaction type' do
      let(:response) { query(query_string, variables: {}, context: context) }
      let_it_be(:posted, reload: true) do
        create(
          :posted_tran,
          account: account,
          owner: user,
          merchant_location: "Your Mom's House",
          card: card
        )
      end
      let_it_be(:bill, reload: true) do
        create(
          :bill,
          source: posted,
          account: account,
          creator: user,
          day_one: Date.tomorrow.day,
          starts_on: Date.current
        )
      end

      it 'should return the expected response' do
        tx =
          OpenStruct.new(
            response.data['transactions'].find { |t| t['id'] == posted.id.to_s }
          )
        posted.reload

        expect(tx).to have_attributes(
          id: posted.id.to_s,
          account: ({ 'id' => account.id.to_s }),
          amountInCents: posted.amount_in_cents,
          appliedRules: [],
          categoryName: 'other expense',
          category:
            (
              {
                'id' =>
                  Category
                    .for_user(user)
                    .find_by(name: 'other expense')
                    .id
                    .to_s,
                'name' => 'other expense'
              }
            ),
          comments: [],
          displayDate: posted.display_date&.iso8601,
          description: posted.description,
          goal: nil,
          subaccount: nil,
          merchantHoldExpiresAt: nil,
          name: posted.name,
          occurredAt: posted.occurred_at.to_date.iso8601,
          merchantLocation: "Your Mom's House",
          card: {
            'id' => card.id.to_s
          },
          supportConversation: nil,
          ownership: 'personal',
          pending: false,
          rollup: false,
          transfer: nil,
          transferCompletionEstimate: nil,
          checkDepositCompletionEstimate: nil,
          billPayment: {
            'id' => posted.bill_payment&.id&.to_s
          },
          originatedBills: [{ 'id' => bill.id.to_s }],
          sourceType: 'BillPayment',
          sourceId: posted.bill_payment&.id&.to_s,
          recurringTransferFrequency: nil,
          owner: {
            'id' => user.id.to_s
          },
          statusTimeline: [
            {
              'description' => 'Transaction posted',
              'timestamp' => posted.occurred_at.iso8601
            }
          ]
        )
      end
    end
  end

  describe '#resolve' do
    let_it_be(:posted, reload: true) do
      create(
        :posted_tran,
        account: account,
        owner: user,
        merchant_location: "Your Mom's House",
        card: card
      )
    end

    let_it_be(:bill, reload: true) do
      create(
        :bill,
        source: posted,
        account: account,
        creator: user,
        day_one: Date.tomorrow.day,
        starts_on: Date.current
      )
    end

    let_it_be(:pending, reload: true) do
      create(:pending_tran, account: account)
    end
    let_it_be(:goal) do
      create(:goal, creator: user, account: account).tap do |obj|
        obj.ledger_items.create(
          source: posted,
          credit_amount_in_cents: 10_000,
          ending_balance_in_cents: 10_000
        )
      end
    end
    let_it_be(:goal_assigned_tx, reload: true) do
      obj = create(:tran, account: account, amount_in_cents: -500)
      adj = Transactions::SubaccountAdjuster.new(tx: obj, subaccount: goal)
      adj.apply
      expect(adj.errors).to eq []
      obj.reload
      expect(obj.goal_id).to eq goal.id
      obj
    end
    let_it_be(:bill_reserve) do
      create(:bill_reserve, creator: user, account: account).tap do |obj|
        obj.ledger_items.create(
          source: pending,
          credit_amount_in_cents: 10_000,
          ending_balance_in_cents: 10_000
        )
      end
    end
    let_it_be(:bill_reserve_assigned_tx, reload: true) do
      obj = create(:tran, account: account, amount_in_cents: -500)
      adj =
        Transactions::SubaccountAdjuster.new(tx: obj, subaccount: bill_reserve)
      adj.apply
      expect(adj.errors).to eq []
      obj.reload
      expect(obj.subaccount_id).to eq bill_reserve.id
      obj
    end
    let_it_be(:other_posted, reload: true) do
      create(:posted_tran, account: other_user_account)
    end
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
                      goal_assigned_tx.id,
                      bill_reserve_assigned_tx.id
                    ]
      end

      it 'returns all pending transactions a user has when specified' do
        expect(subject.resolve(status: 'pending').map(&:id)).to eq [pending.id]
      end

      it 'returns all posted transactions a user has when specified' do
        expect(subject.resolve(status: 'posted').map(&:id)).to match_array [
                      posted.id,
                      goal_assigned_tx.id,
                      bill_reserve_assigned_tx.id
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
                        goal_assigned_tx.id,
                        bill_reserve_assigned_tx.id
                      ]
        end

        it 'returns specific transactions in a date from-based date range' do
          transactions =
            subject.resolve(from: (1.week.ago - 1.day).strftime('%Y-%m-%d'))
          expect(transactions.map(&:id)).to match_array [
                        pending.id,
                        posted.id,
                        @one_week_ago.id,
                        goal_assigned_tx.id,
                        bill_reserve_assigned_tx.id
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
          before do
            allow(account).to receive(:updated_balance_data).and_return(
              OpenStruct.new(
                available_balance: 100_000,
                current_balance: 100_000
              )
            )
          end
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
                    nickname: 'Cave',
                    balance_in_cents: 10_000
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
            Transfers::Handlers::InternalBook.new(transfer: xfer).process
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
                    nickname: 'Cave',
                    balance_in_cents: 10_000
                  ),
                to: account,
                creator: user,
                amount_in_cents: 10_000
              )
            Transfers::Handlers::InternalBook.new(transfer: xfer).process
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
            account.update(last_available_balance: 1_000_00)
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
                    nickname: 'Cave',
                    balance_in_cents: 10_000
                  ),
                creator: user,
                amount_in_cents: 10_000
              )
            Transfers::Handlers::InternalBook.new(transfer: xfer).process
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
