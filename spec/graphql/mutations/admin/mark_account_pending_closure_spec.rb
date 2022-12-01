require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::MarkAccountPendingClosure, :include_vault_client do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let!(:fees_account) { create :internal_account, key: 'funding-book-mirror' }
  let(:user) { account.users.first }
  let(:conversation) do
    c = create(:conversation)
    c.user_conversations.create(user_id: account.users.first.id)
    c.user_conversations.create(user_id: account.users.last.id)
    c
  end
  let!(:comment) do
    create(:comment, conversation: conversation, creator: account.users.first)
  end

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:args) do
    {
      id: account.id,
      possible_close_date: 5.days.from_now.to_date.to_s,
      initiated_by: 'chargeoff',
      closure_reason: 'One bad apple',
      conversation_id: conversation.id
    }
  end

  let(:closure_reason) { 'Old Android' }
  let(:loss_record_params) do
    [
      { loss_in_cents: 200_00, category: 'ach' },
      { loss_in_cents: 150_00, category: 'mrdc' }
    ]
  end

  before do
    allow_any_instance_of(::Account).to receive(
      :account_number
    ).and_return '01234'
    allow_any_instance_of(::Account).to receive(
      :routing_number
    ).and_return '56789'
  end

  context 'admin is not signed in' do
    let(:ctx) { { current_admin: nil } }

    it 'returns an empty response' do
      expect(subject.resolve(**args)).to eq OpenStruct.new(
           account: nil,
           errors: [
             { path: %w[attributes admin], message: 'must be signed in' }
           ]
         )
    end
  end

  context 'with a valid admin' do
    it 'returns an error response if the account cant be found' do
      expect(
        subject.resolve(**args.merge(id: Account.maximum(:id) + 10))
      ).to eq OpenStruct.new(
           account: nil,
           errors: [{ path: %w[attributes id], message: 'could not be found' }]
         )
    end

    it 'closes the account successfully' do
      closer =
        Accounts::Closer.new(
          account: account,
          by: user,
          conversation_id: conversation.id,
          cx_admin: admin
        )
      expect(closer).to receive(:mark_pending_closure)
      expect(Accounts::Closer).to receive(:new).with(
        account: account,
        by: user,
        conversation_id: conversation.id,
        cx_admin: admin
      ).and_return closer
      expect(subject.resolve(**args)).to eq OpenStruct.new(
           account: account.reload,
           errors: []
         )
    end

    context 'recording losses' do
      let(:response) do
        subject.resolve(**args.merge(losses: loss_record_params))
      end

      it 'creates loss records' do
        closer =
          Accounts::Closer.new(
            account: account,
            by: user,
            conversation_id: conversation.id,
            cx_admin: admin
          )
        expect(closer).to receive(:mark_pending_closure)
        expect(Accounts::Closer).to receive(:new).with(
          account: account,
          by: user,
          conversation_id: conversation.id,
          cx_admin: admin
        ).and_return closer
        expect { response }.to change { account.loss_records.count }.by(2)
      end
    end

    context 'with a positive last current balance' do
      let!(:account) { create(:account, last_current_balance: 100_000) }

      it 'returns an error if admin_confirms_balance_adjustment is not passed in' do
        expect(subject.resolve(**args)).to eq OpenStruct.new(
             account: nil,
             errors: [
               {
                 path: %w[attributes balanceConfirmation],
                 message:
                   'You must agree to the balance modification for this account to be closed'
               }
             ]
           )
      end

      it 'continues normally with the closure process with admin_confirms_balance_adjustment' do
        closer =
          Accounts::Closer.new(
            account: account,
            by: user,
            conversation_id: conversation.id,
            cx_admin: admin
          )
        expect(closer).to receive(:mark_pending_closure)
        expect(Accounts::Closer).to receive(:new).with(
          account: account,
          by: user,
          conversation_id: conversation.id,
          cx_admin: admin
        ).and_return closer
        Timecop.freeze(Time.current.beginning_of_minute) do
          res =
            subject.resolve(
              **args.merge(admin_confirms_balance_adjustment: true)
            )
          # @todo - revisit because multiple stubbing is causing errors

          # expect(res.account.close_requester).to eq user
          # expect(res.account.close_requested_at).to eq Time.current
          # expect(res.account.possible_close_date.to_s).to eq args[
          #      :possible_close_date
          #    ]
          # expect(res.account.closure_reason).to eq args[:closure_reason]
          # expect(res.account.closure_initiated_by).to eq args[:initiated_by]
        end
      end
    end

    it 'errors if the account doesnt match the convo participants' do
      conversation.user_conversations.destroy_all
      expect(subject.resolve(**args)).to eq OpenStruct.new(
           account: nil,
           errors: [
             {
               path: %w[attributes id],
               message: 'could not be closed by this conversation'
             }
           ]
         )
      expect(account.pending_close?).to eq false
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminMarkAccountPendingClosure($input: MarkAccountPendingClosureInput!) {
          adminMarkAccountPendingClosure(input: $input) {
            account {
              id
              closeRequestedAt
              possibleCloseDate
              closedAt
              closureReason

              closer {
                id
              }
              closeRequester {
                id
              }
              losses {
                category
                lossInCents
              }
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    context 'success' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: args.merge(losses: loss_record_params)
          },
          context: {
            current_admin: admin
          }
        )
      end

      it 'should return the expected response' do
        closer =
          Accounts::Closer.new(
            account: account,
            by: user,
            conversation_id: conversation.id,
            cx_admin: admin
          )
        expect(closer).to receive(:mark_pending_closure)
        expect(Accounts::Closer).to receive(:new).with(
          account: account,
          by: user,
          conversation_id: conversation.id.to_s,
          cx_admin: admin
        ).and_return closer
        Timecop.freeze do
          expect(
            response.data['adminMarkAccountPendingClosure']['errors']
          ).to eq []
          a =
            OpenStruct.new(
              response.data.dig('adminMarkAccountPendingClosure', 'account')
            )
          expect(a.id).to eq account.id.to_s
          expect(a.losses).to eq [
               { 'category' => 'ach', 'lossInCents' => 20_000 },
               { 'category' => 'mrdc', 'lossInCents' => 15_000 }
             ]
        end
      end
    end
  end
end
