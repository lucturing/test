require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateTransfer do
  let(:to) { create(:account) }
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
      notes: 'Hello darkness my old friend'
    }
  end

  before do
    allow_any_instance_of(Account).to receive(:issue_cards).and_return true
  end

  describe '#resolve' do
    before do
      AccessibleCounterparty.create!(
        counterparty: from, user: user, added_by_id: user.id
      )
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
        creator = Transfers::Creator.new(data: {}, user: user)
        expect(creator).to receive(:create)
        expect(Transfers::Creator).to receive(:new).with(
          user: user, data: args.merge(service: 'sameday')
        ).and_return creator
        subject.resolve(args)
      end

      it 'calls to the creator with the correct arguments for a transfer thats not the first' do
        # create the first transfer
        subject.resolve(args)

        creator = Transfers::Creator.new(data: {}, user: user)
        expect(creator).to receive(:create)
        expect(Transfers::Creator).to receive(:new).with(
          user: user, data: args
        ).and_return creator
        subject.resolve(args)
      end

      it 'returns the expected successful response' do
        resp = subject.resolve(args)
        expect(resp.transfer).to be_a Transfer
        expect(resp.errors).to be_empty
      end

      context 'with a counterparty created by your partner' do
        let(:partner) { to.users.last }
        let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
        let(:partner_from) { create(:counterparty, creator: partner) }

        before do
          AccessibleCounterparty.create!(
            counterparty: partner_from, user: partner, added_by_id: partner.id
          )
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
    end
  end

  describe 'integration' do
    let(:mutation_string) do
      <<-GRAPHQL
      mutation createTransfer($input: CreateTransferInput!) {
        createTransfer(input: $input) {
          transfer {
            id
            amountInCents
            zetaContext
            service
            processAt
            processOn
            status
            notes
            from {
              ... on Account {
                id
              }
              ... on Counterparty {
                id
              }
              ... on Subaccount {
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
              ... on Subaccount {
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
                  ... on Subaccount {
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
    end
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
        AccessibleCounterparty.create!(
          counterparty: from, user: user, added_by_id: user.id
        )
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
        from.goal_ledger_items.create(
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
      let!(:from) do
        create(:goal, account: to, user_ids: to.user_ids, creator: user)
      end
      let!(:goal_adjustment) do
        from.goal_ledger_items.create(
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
        expect(xfer['id']).to_not eq nil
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
      let(:to) { create(:account) }
      let!(:user) { to.users.first }
      let!(:from) do
        create(:goal, account: to, user_ids: [create(:user).id], creator: user)
      end
      let!(:goal_adjustment) do
        from.goal_ledger_items.create(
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
        expect(errors).to eq [
             {
               'message' => 'could not be found',
               'path' => %w[attributes fromId]
             }
           ]
      end

      # it 'should return the failed transfer error if the ledger item isnt persisted' do
      #   from.update(user_ids: to.user_ids)
      #   expect(from).to receive_message_chain(
      #     :goal_ledger_items,
      #     :create
      #   ).and_return GoalLedgerItem.new
      #   xfer = response.data.dig('createTransfer', 'transfer')
      #   errors = response.data.dig('createTransfer', 'errors')
      #   expect(xfer['id']).to_not eq nil
      #   expect(xfer['status']).to eq 'canceled'
      #   expect(xfer['transactions']).to be_empty
      #   expect(errors).to eq [
      #        {
      #          'message' => "Subaccount #{from.id} was unable to be transferred from",
      #          'path' => %w[attributes from]
      #        }
      #      ]
      # end
    end
  end
end
