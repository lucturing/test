require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::AdminEditCard do
  let(:admin) { create(:admin) }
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

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { { current_admin: nil } }

      it 'returns an error response' do
        ctx.update(current_admin: nil)
        expect(subject.resolve(id: card.id, status: 'active')).to eq OpenStruct
             .new(
             card: nil,
             errors: [path: %w[attributes admin], message: 'must be signed in']
           )
      end
    end

    context 'with an authenticated admin' do
      it 'returns an error response if the card id is invalid' do
        expect(subject.resolve(id: 1234, status: 'active')).to eq OpenStruct
             .new(
             card: nil,
             errors: [path: %w[attributes id], message: 'could not be found']
           )
      end

      it 'returns an error if the card is from miser' do
        card.update(bank_client: 'miser')
        expect(
          subject.resolve(id: card.id, status: card_status)
        ).to eq OpenStruct.new(
             card: nil,
             errors: [
               {
                 path: %w[attributes id],
                 message:
                   'That card cannot be edited this way. Please call the number on the back of the card.'
               }
             ]
           )
      end

      context 'when editing status' do
        it 'changes an unactivated card to active' do
          allow_any_instance_of(Vault::Interfaces::Treasury::Card).to receive(
              :update
            )
            .with(id: card.tp_id, params: { status: 'active' })
            .and_return(
              Vault::Responses::TreasuryPrime.new(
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
              Vault::Responses::TreasuryPrime.new(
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
              Vault::Responses::TreasuryPrime.new(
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
              Vault::Responses::TreasuryPrime.new(
                OpenStruct.new(
                  body: { id: card.tp_id, status: 'terminated' }.to_json
                )
              )
            )

          expect(
            subject.resolve(id: card.id, status: 'terminated', reason: 'stolen')
          ).to eq OpenStruct.new(card: card.reload, errors: [])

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
end
