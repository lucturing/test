require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditCard do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:card_status) { 'unactivated' }
  let(:card) do
    create(
      :card,
      account: account,
      user: user,
      status: card_status,
      tp_id: 'abc123',
      bank_client: 'fbo'
    )
  end

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(id: card.id, status: 'active')).to eq OpenStruct
             .new(
             card: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      it 'updates the name' do
        expect(card.name).to eq nil
        subject.resolve(id: card.id, name: 'Test')
        expect(card.reload.name).to eq 'Test'
      end

      context 'setting a pin' do
        it 'calls to update the pin' do
          updater = Cards::Updater.new(card: card, user: user)
          expect(updater).to receive(:set_pin).with(pin: 1234)
          expect(Cards::Updater).to receive(:new).with(
            card: card,
            user: user
          ).and_return updater

          expect(subject.resolve(id: card.id, pin: 1234)).to eq OpenStruct.new(
               card: card,
               errors: []
             )
        end

        it 'raises an error if the pin is invalid' do
          expect(subject.resolve(id: card.id, pin: 123)).to eq OpenStruct.new(
               card: card,
               errors: [
                 {
                   path: %w[attributes pin],
                   message: 'Your pin must be 4 digits.'
                 }
               ]
             )
        end
      end

      context 'when editing limits' do
        context 'feature flag is off' do
          context 'for a user without permission' do
            it 'returns an error' do
              expect(card.user.team_member?).to eq false
              expect(
                subject.resolve(id: card.id, limit_amount_in_cents: 123_12)
              ).to eq OpenStruct.new(
                   card: nil,
                   errors: [
                     {
                       path: %w[attributes limitAmountInCents],
                       message:
                         "Sorry, you can't edit your card limits at this time."
                     }
                   ]
                 )
            end
          end

          context 'for a user with permission' do
            before do
              user.update(email: user.email.split('@').first + '@askzeta.com')
            end

            it 'updates the limit amount' do
              r = subject.resolve(id: card.id, limit_amount_in_cents: 123_12)
              expect(r.card.id).to eq card.id
              expect(r.errors).to eq []
              expect(
                r.card.limit_restrictions.first.amount_in_cents
              ).to eq 123_12
            end

            it 'returns an error if the limit is above the threshold' do
              card.account.bank.update(standard_day_physical_card_limit: 100_00)
              r = subject.resolve(id: card.id, limit_amount_in_cents: 123_12)
              expect(r.card.id).to eq card.id
              expect(r.errors).to eq(
                [
                  {
                    path: %w[attributes limitAmountInCents],
                    message: '$123.12 is over the max limit of $100.00'
                  }
                ]
              )
            end
          end
        end

        context 'feature flag is on' do
          before do
            allow(ENV).to receive(:fetch) do |key, default|
              key == 'ENABLE_CARD_LIMIT_EDIT' ? 'true' : default
            end
          end

          context 'for a user without permission' do
            it 'returns an error' do
              expect(
                subject.resolve(id: card.id, limit_amount_in_cents: 123_12)
              ).to eq OpenStruct.new(
                   card: nil,
                   errors: [
                     {
                       path: %w[attributes limitAmountInCents],
                       message:
                         "Sorry, you can't edit your card limits at this time."
                     }
                   ]
                 )
            end
          end

          context 'for a user with permission' do
            let!(:subscription) do
              create(
                :subscription,
                :active,
                subscriber: create(:household, teams: [account.team])
              )
            end

            it 'updates the limit amount' do
              r = subject.resolve(id: card.id, limit_amount_in_cents: 123_12)
              expect(r.card.id).to eq card.id
              expect(r.errors).to eq []
              expect(
                r.card.limit_restrictions.first.amount_in_cents
              ).to eq 123_12
            end
          end
        end
      end

      context 'when editing status' do
        it 'changes an unactivated card to active' do
          allow_any_instance_of(Vault::Interfaces::Treasury::Card).to receive(
              :update
            )
            .with(id: card.tp_id, params: { status: 'active' })
            .and_return(
              Vault::Responses::Generic.new(
                OpenStruct.new(
                  body: { id: card.tp_id, status: 'active' }.to_json
                )
              )
            )
          expect(
            subject.resolve(id: card.id, status: 'active')
          ).to eq OpenStruct.new(card: card.reload, errors: [])

          expect(card.status).to eq 'active'
        end

        it 'changes an activated card to suspended' do
          card.update(status: 'active')
          allow_any_instance_of(Vault::Interfaces::Treasury::Card).to receive(
              :update
            )
            .with(id: card.tp_id, params: { status: 'suspended' })
            .and_return(
              Vault::Responses::Generic.new(
                OpenStruct.new(
                  body: { id: card.tp_id, status: 'suspended' }.to_json
                )
              )
            )
          expect(
            subject.resolve(id: card.id, status: 'suspended')
          ).to eq OpenStruct.new(card: card.reload, errors: [])

          expect(card.status).to eq 'suspended'
        end

        it 'changes an suspended card to active' do
          card.update(status: 'suspended')
          allow_any_instance_of(Vault::Interfaces::Treasury::Card).to receive(
              :update
            )
            .with(id: card.tp_id, params: { status: 'active' })
            .and_return(
              Vault::Responses::Generic.new(
                OpenStruct.new(
                  body: { id: card.tp_id, status: 'active' }.to_json
                )
              )
            )
          expect(
            subject.resolve(id: card.id, status: 'active')
          ).to eq OpenStruct.new(card: card.reload, errors: [])

          expect(card.status).to eq 'active'
        end

        it 'changes an active card to terminated' do
          allow_any_instance_of(Vault::Interfaces::Treasury::Card).to receive(
              :update
            )
            .with(id: card.tp_id, params: { status: 'terminated' })
            .and_return(
              Vault::Responses::Generic.new(
                OpenStruct.new(
                  body: { id: card.tp_id, status: 'terminated' }.to_json
                )
              )
            )
          allow_any_instance_of(Cards::IssuanceRecorder).to receive(
            :issue_new_card
          ).and_return CardIssueRecord.new
          allow_any_instance_of(User).to receive(:owner_id_for_account).with(
            card.account
          ).and_return 'abc123'
          expect(
            subject.resolve(id: card.id, status: 'terminated', reason: 'stolen')
          ).to eq OpenStruct.new(
               card: card.reload,
               errors: [
                 {
                   path: %w[attributes status],
                   message:
                     "Card was canceled, but its replacement couldn't be issued. Please contact your Concierge."
                 }
               ]
             )

          expect(card.status).to eq 'terminated'
          expect(card.termination_reason).to eq 'stolen'
        end

        it 'returns an error if you try and terminate a card without a reason' do
          expect(
            subject.resolve(id: card.id, status: 'terminated')
          ).to eq OpenStruct.new(
               card: card.reload,
               errors: [
                 {
                   path: %w[attributes status],
                   message: "You can't cancel a card without a valid reason."
                 }
               ]
             )

          expect(card.status).to eq 'unactivated'
          expect(card.termination_reason).to eq nil
        end
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation editCard($input: EditCardInput!) {
        editCard(input: $input) {
          card {
            id
            status
          }

          errors {
            path
            message
          }
        }
      }
      GRAPHQL

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            id: card.id,
            status: 'active'
          }
        },
        context: ctx
      )
    end

    before do
      allow_any_instance_of(Vault::Interfaces::Treasury::Card).to receive(
          :update
        )
        .with(id: card.tp_id, params: { status: 'active' })
        .and_return(
          Vault::Responses::Generic.new(
            OpenStruct.new(body: { id: card.tp_id, status: 'active' }.to_json)
          )
        )
    end

    it 'should return the expected response' do
      c = response.data.dig('editCard', 'card')
      expect(c['id']).to eq card.id.to_s
      expect(c['status']).to eq 'active'
    end
  end
end
