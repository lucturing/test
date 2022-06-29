require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateTransfer do
  let(:to) { create(:account, :with_limits) }
  let!(:user) { to.users.first }
  let!(:from) { create(:counterparty, creator: user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:args) do
    {
      amount_in_cents: 10_000,
      from_id: from.id,
      from_type: from.class.to_s,
      to_id: to.id,
      to_type: to.class.to_s,
      process_on: Date.current.to_s,
      service: 'standard',
      process_now: false,
      disbursements: [],
      context: 'transfer',
      notes: 'Hello darkness my old friend',
      memo: 'imagine that',
      original_transfer_id: nil,
      include_full_available_account_balance: true
    }
  end

  before do
    allow_any_instance_of(Account).to receive(:issue_cards).and_return true
  end

  describe '#resolve' do
    before do
      allow_any_instance_of(Account).to receive(:issue_cards).and_return true
    end

    context 'user is not signed in' do
      let(:ctx) { { current_user: nil } }

      it 'returns an empty response' do
        expect(subject.resolve(args)).to eq OpenStruct.new(
             transfer: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with a logged in user' do
      it 'returns the expected recurring transfer if valid and persisted' do
        resp = subject.resolve(args)
        expect(resp.transfer).to_not be_nil
        expect(resp.transfer).to have_attributes(
          amount_in_cents: 10_000,
          from_id: from.id,
          from_type: from.class.to_s,
          to_id: to.id,
          to_type: to.class.to_s,
          process_now: false,
          disbursements: [],
          context: 'transfer',
          notes: 'Hello darkness my old friend',
          memo: 'imagine that',
          original_transfer_id: nil,
          include_full_available_account_balance: true
        )
        expect(resp.errors).to be_empty
      end

      it 'accepts process_at when process_on is blank' do
        resp =
          subject.resolve(
            args.merge(process_on: nil, process_at: 2.days.from_now)
          )
        expect(resp.transfer.process_on).to eq 2.days.from_now.to_date
        expect(resp.errors).to be_empty
      end

      it 'ignores process_at when process_on is present' do
        resp =
          subject.resolve(
            args.merge(process_on: 1.day.from_now, process_at: 2.days.from_now)
          )
        expect(resp.transfer.process_on).to eq 1.day.from_now.to_date
        expect(resp.errors).to be_empty
      end

      it 'returns formatted errors if theyre present' do
        resp = subject.resolve(args.merge(amount_in_cents: 0))
        expect(resp.transfer.persisted?).to eq false
        expect(resp.errors).to eq [
             { path: %w[attributes amountInCents], message: "can't be zero" }
           ]
      end

      it 'calls to the creator with the correct arguments' do
        creator = Transfers::Creator.new(data: args, user: user)
        expect(creator).to receive(:create)
        expect(Transfers::Creator).to receive(:new).with(
          user: user,
          data: args
        ).and_return creator
        subject.resolve(args)
      end

      it 'calls to the creator with the correct arguments for a transfer thats not the first' do
        # create the first transfer
        subject.resolve(args)

        creator = Transfers::Creator.new(data: args, user: user)
        expect(creator).to receive(:create)
        expect(Transfers::Creator).to receive(:new).with(
          user: user,
          data: args
        ).and_return creator
        subject.resolve(args)
      end

      it 'returns the expected successful response' do
        resp = subject.resolve(args)
        expect(resp.transfer).to be_a Transfer
        expect(resp.errors).to be_empty
      end

      context 'with an optional idempotency key' do
        it 'calls the transfer creator' do
          creator = Transfers::Creator.new(data: args, user: user)
          expect(creator).to receive(:create)
          expect(Transfers::Creator).to receive(:new).with(
            user: user,
            data: args
          ).and_return creator
          subject.resolve(args.merge(idempotency_key: 'abc123'))
        end

        it 'aborts the transfer creation process if a dupe ikey is used' do
          subject.resolve(args.merge(idempotency_key: 'abc123'))

          expect(
            subject.resolve(args.merge(idempotency_key: 'abc123'))
          ).to eq OpenStruct.new(
               transfer: nil,
               errors: [
                 {
                   path: %w[attributes idempotencyKey],
                   message:
                     'Sorry, it looks like this was a duplicate attempt. Please restart your app and try again'
                 }
               ]
             )
        end
      end

      context 'with a counterparty created by your partner' do
        let(:partner) { to.users.last }
        let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
        let(:partner_from) { create(:counterparty, creator: partner) }

        before do
          allow_any_instance_of(Account).to receive(
            :issue_cards
          ).and_return true
        end
        it 'creates the paysomeone transfer for a counterparty thats my partners' do
          args2 = {
            amount_in_cents: 10_000,
            from_id: partner_from.id,
            from_type: partner_from.class.to_s,
            to_id: to.id,
            to_type: to.class.to_s,
            process_on: Date.current.to_s,
            service: 'standard',
            process_now: false,
            disbursements: [],
            context: 'paysomeone',
            notes: 'Hello darkness my old friend'
          }
          resp = subject.resolve(args2)
          expect(resp.transfer).to be_a Transfer
          expect(resp.transfer.from).to eq partner_from
          expect(resp.transfer.from.creator).to eq partner
          expect(resp.transfer.creator).to eq user
          expect(resp.errors).to be_empty
        end
      end

      context 'zeta ach' do
        let(:account) do
          create(
            :account,
            :with_limits,
            :miser,
            team: create(:team, name: 'FROM TEAM')
          )
        end
        let(:account2) do
          create(
            :account,
            :with_limits,
            owners: account.users,
            team: create(:team, name: 'TO TEAM')
          )
        end
        let!(:user) { account.users.first }

        it 'allows an internal ach thats over the limit b/c its bypassed' do
          args2 = {
            amount_in_cents: 15_000_000,
            from_id: account.id,
            from_type: account.class.to_s,
            to_id: account2.id,
            to_type: account2.class.to_s,
            process_on: Date.current.to_s,
            service: 'standard',
            process_now: false
          }

          resp = subject.resolve(args2)
          xf = resp.transfer
          expect(xf).to be_a Transfer
          expect(xf.from).to eq account
          expect(xf.creator).to eq user
          expect(xf.service).to eq 'sameday'
          expect(xf.bypass_ach_limit?).to eq true
          expect(resp.errors).to be_empty
        end

        context 'from a goal crossbank to an account' do
          let(:goal) { create(:goal, account: account) }
          before do
            goal.ledger_items.create(
              credit_amount_in_cents: 1_528_200,
              debit_amount_in_cents: 0,
              ending_balance_in_cents: 1_528_200
            )
          end
          it 'returns a safe error' do
            args2 = {
              amount_in_cents: 15_000_000,
              from_id: goal.id,
              from_type: goal.class.to_s,
              to_id: account2.id,
              to_type: account2.class.to_s,
              process_on: Date.current.to_s,
              service: 'standard',
              process_now: false
            }

            resp = subject.resolve(args2)
            expect(resp.errors).to eq [
                 {
                   message:
                     "You can't transfer from FROM TEAM goals to TO TEAM ATS. Please change the account and try again.",
                   path: %w[attributes fromId]
                 }
               ]
            expect(resp.transfer).to_not be_nil
            expect(resp.transfer.id).to eq nil
          end
        end

        context 'from a bill reserve crossbank to an account' do
          let(:bill_reserve) { create(:bill_reserve, account: account) }
          before do
            bill_reserve.ledger_items.create(
              credit_amount_in_cents: 1_528_200,
              debit_amount_in_cents: 0,
              ending_balance_in_cents: 1_528_200
            )
          end
          it 'returns a safe error' do
            args2 = {
              amount_in_cents: 15_000_000,
              from_id: bill_reserve.id,
              from_type: bill_reserve.class.to_s,
              to_id: account2.id,
              to_type: account2.class.to_s,
              process_on: Date.current.to_s,
              service: 'standard',
              process_now: false
            }

            resp = subject.resolve(args2)
            expect(resp.errors).to eq [
                 {
                   message:
                     "You can't transfer from FROM TEAM bill reserves to TO TEAM ATS. Please change the account and try again.",
                   path: %w[attributes fromId]
                 }
               ]
            expect(resp.transfer).to_not be_nil
            expect(resp.transfer.id).to eq nil
          end
        end
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation createTransfer($input: CreateTransferInput!) {
        createTransfer(input: $input) {
          transfer {
            id
            amountInCents
            zetaContext
            service
            processAt
            processOn
            includeFullAvailableAccountBalance
            status
            notes
            from {
              ... on Account {
                id
              }
              ... on Counterparty {
                id
              }
              ... on Goal {
                id
              }
            }
            to {
              ... on Account {
                id
              }
              ... on Counterparty {
                id
              }
              ... on Goal {
                id
              }
            }
            transactions {
              id
              amountInCents
              code
            }
            disbursements {
              id
              effects {
                amountInCents
                to {
                  ... on Account {
                    id
                  }
                  ... on Goal {
                    id
                  }
                }
              }
            }
          }
          errors {
            path
            message
          }
        }
      }
      GRAPHQL
    let(:args) do
      {
        amount_in_cents: 10_000,
        from_id: from.id.to_s,
        from_type: from.class.to_s,
        to_id: to.id.to_s,
        to_type: to.class.to_s,
        service: 'standard',
        process_on: Date.current.to_s,
        notes: 'for pricey cat'
      }
    end

    let(:response) do
      mutation(mutation_string, variables: { input: args }, context: ctx)
    end

    context 'where from is a counterparty' do
      before do
        allow_any_instance_of(Account).to receive(:issue_cards).and_return true
      end

      it 'maintains legacy processAt' do
        legacy =
          mutation(
            mutation_string,
            variables: {
              input:
                args.except(:process_on).merge(process_at: Date.current.to_s)
            },
            context: ctx
          )
        xfer = legacy.data.dig('createTransfer', 'transfer')
        expect(xfer).to be_present
        expect(xfer['id']).to_not eq nil
        expect(xfer['amountInCents']).to eq 10_000
        expect(xfer['service']).to eq 'sameday'
        expect(xfer['processAt']).to eq Date.current&.iso8601
        expect(xfer['processOn']).to eq Date.current&.iso8601
        expect(xfer['notes']).to eq 'for pricey cat'
        expect(xfer.dig('from', 'id')).to eq from.id.to_s
        expect(xfer.dig('to', 'id')).to eq to.id.to_s
      end

      it 'should return the expected response' do
        xfer = response.data.dig('createTransfer', 'transfer')
        expect(xfer).to be_present
        expect(xfer['id']).to_not eq nil
        expect(xfer['amountInCents']).to eq 10_000
        expect(xfer['includeFullAvailableAccountBalance']).to be false
        expect(xfer['service']).to eq 'sameday'
        expect(xfer['processAt']).to eq Date.current&.iso8601
        expect(xfer['processOn']).to eq Date.current&.iso8601
        expect(xfer['notes']).to eq 'for pricey cat'
        expect(xfer.dig('from', 'id')).to eq from.id.to_s
        expect(xfer.dig('to', 'id')).to eq to.id.to_s
      end
    end

    context 'with a processable book transfer' do
      let(:to) { create(:account) }
      let!(:user) { to.users.first }
      let!(:from) do
        create(:goal, account: to, user_ids: to.user_ids, creator: user)
      end
      let!(:goal_adjustment) do
        from.ledger_items.create(
          credit_amount_in_cents: 500_000,
          ending_balance_in_cents: 500_000,
          source: user
        )
      end
      let(:args) do
        {
          amount_in_cents: 10_000,
          from_id: from.id.to_s,
          from_type: from.class.to_s,
          to_id: to.id.to_s,
          to_type: to.class.to_s,
          service: 'standard',
          process_now: true
        }
      end

      it 'should return transactions with the transfer' do
        xfer = response.data.dig('createTransfer', 'transfer')
        expect(xfer['id']).to_not eq nil
        expect(xfer['transactions']).to_not be_empty
      end
    end

    context 'with a book transfer where the from has insufficient funds' do
      let(:to) { create(:account) }
      let!(:user) { to.users.first }
      let!(:from) { create(:goal, account: to, creator: user) }
      let!(:goal_adjustment) do
        from.ledger_items.create(
          credit_amount_in_cents: 8_000,
          ending_balance_in_cents: 8_000,
          source: user
        )
      end
      let(:args) do
        {
          amount_in_cents: 10_000,
          from_id: from.id.to_s,
          from_type: from.class.to_s,
          to_id: to.id.to_s,
          to_type: to.class.to_s,
          service: 'standard',
          process_now: true
        }
      end

      it 'should return errors with no transactions' do
        xfer = response.data.dig('createTransfer', 'transfer')
        errors = response.data.dig('createTransfer', 'errors')
        expect(xfer['id']).to eq nil
        expect(xfer['status']).to eq 'canceled'
        expect(xfer['transactions']).to be_empty
        expect(errors).to eq [
             {
               'path' => %w[attributes amountInCents],
               'message' =>
                 "#{
                   from.nickname
                 } balance is $80.00, and not enough for this transfer."
             }
           ]
      end
    end

    context 'with a book transfer where the from and to cant be transferred between each other' do
      let(:to) do
        create(:account, :with_limits, team: create(:team, name: 'HHHGU'))
      end
      let!(:user) { to.users.first }
      let!(:from) do
        create(
          :goal,
          account:
            create(:account, :with_limits, team: create(:team, name: 'UGHHH')),
          creator: user
        )
      end
      let!(:goal_adjustment) do
        from.ledger_items.create(
          credit_amount_in_cents: 500_000,
          ending_balance_in_cents: 500_000,
          source: user
        )
      end
      let(:args) do
        {
          amount_in_cents: 10_000,
          from_id: from.id.to_s,
          from_type: from.class.to_s,
          to_id: to.id.to_s,
          to_type: to.class.to_s,
          service: 'standard',
          process_now: true
        }
      end

      it 'should return errors with no transactions' do
        xfer = response.data.dig('createTransfer', 'transfer')
        errors = response.data.dig('createTransfer', 'errors')
        expect(xfer['id']).to eq nil
        expect(xfer['status']).to eq 'canceled'
        expect(xfer['transactions']).to be_empty
        expected = [
          {
            'message' =>
              "You can't transfer from UGHHH goals to HHHGU ATS. Please change the account and try again.",
            'path' => %w[attributes fromId]
          }
        ]
        expect(errors).to match_array expected
      end

      # it 'should return the failed transfer error if the ledger item isnt persisted' do
      #   from.update(user_ids: to.user_ids)
      #   expect(from).to receive_message_chain(
      #     :ledger_items,
      #     :create
      #   ).and_return LedgerItem.new
      #   xfer = response.data.dig('createTransfer', 'transfer')
      #   errors = response.data.dig('createTransfer', 'errors')
      #   expect(xfer['id']).to_not eq nil
      #   expect(xfer['status']).to eq 'canceled'
      #   expect(xfer['transactions']).to be_empty
      #   expect(errors).to eq [
      #        {
      #          'message' => "Goal #{from.id} was unable to be transferred from",
      #          'path' => %w[attributes from]
      #        }
      #      ]
      # end
    end
  end
end
