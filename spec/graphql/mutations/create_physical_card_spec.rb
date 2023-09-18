require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreatePhysicalCard, :include_vault_client do
  let!(:physical_card_product) { create(:card_product, modality: 'physical') }
  let(:account) do
    create(
      :account,
      include_tp_owner_ids: true,
      current_balance: 300_00,
      available_balance: 300_00
    )
  end
  let(:user) { account.users.first }

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  before do
    allow(ENV).to receive(:fetch) do |key, default|
      case key
      when 'CHARGE_CARD_FEES'
        'true'
      else
        default
      end
    end
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(account_id: account.id)).to eq OpenStruct.new(
             card: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      context 'user has no cards on this account' do
        it 'issues a new card' do
          expect { subject.resolve(account_id: account.id) }.to change {
            user.reload.cards.physical.count
          }.by(1)
        end

        it 'does not charge a fee' do
          card = subject.resolve(account_id: account.id).card
          expect(
            card.card_issue_record.fee_code
          ).to eq Cards::FeeCodeDeriver::FREE_CODE
        end
      end

      context 'user has a terminated card' do
        let!(:terminated_card) do
          create(
            :card,
            :physical,
            user: user,
            account: account,
            status: Card::TERMINATED
          )
        end

        it 'issues a new card' do
          expect { subject.resolve(account_id: account.id) }.to change {
            user.reload.cards.physical.count
          }.by(1)
        end

        it 'charges a fee' do
          card = subject.resolve(account_id: account.id).card
          expect(
            card.card_issue_record.fee_code
          ).to eq Cards::FeeCodeDeriver::ACTIVE_REPLACEMENT_CODE
        end

        context 'user does not have enough funds' do
          let(:account) do
            create(
              :account,
              include_tp_owner_ids: true,
              current_balance: 2,
              available_balance: 2
            )
          end

          it 'does not issue a new card' do
            expect { subject.resolve(account_id: account.id) }.not_to change {
              user.reload.cards.physical.count
            }
          end

          it 'returns an error response' do
            expect(subject.resolve(account_id: account.id)).to eq OpenStruct
                 .new(
                 card: nil,
                 errors: [
                   {
                     path: %w[attributes account],
                     message:
                       'There are not enough funds to replace your card. Please add funds to your account and try again.'
                   }
                 ]
               )
          end
        end
      end

      context 'user has an unactivated card' do
        let!(:unactivated_card) do
          create(
            :card,
            :physical,
            user: user,
            account: account,
            status: Card::UNACTIVATED
          )
        end

        it 'does not issue a new card' do
          expect { subject.resolve(account_id: account.id) }.not_to change {
            user.reload.cards.physical.count
          }
        end

        it 'returns an error response' do
          expect(subject.resolve(account_id: account.id)).to eq OpenStruct.new(
               card: nil,
               errors: [
                 {
                   path: %w[attributes account],
                   message:
                     'You already have an active physical card for this account.'
                 }
               ]
             )
        end
      end

      context 'user has an active card' do
        let!(:active_card) do
          create(
            :card,
            :physical,
            user: user,
            account: account,
            status: Card::ACTIVE
          )
        end

        it 'does not issue a new card' do
          expect { subject.resolve(account_id: account.id) }.not_to change {
            user.reload.cards.physical.count
          }
        end

        it 'returns an error response' do
          expect(subject.resolve(account_id: account.id)).to eq OpenStruct.new(
               card: nil,
               errors: [
                 {
                   path: %w[attributes account],
                   message:
                     'You already have an active physical card for this account.'
                 }
               ]
             )
        end
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation createPhysicalCard($input: CreatePhysicalCardInput!) {
        createPhysicalCard(input: $input) {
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
            account_id: account.id
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      puts response.inspect if response.errors.present?

      c = response.data.dig('createPhysicalCard', 'card')
      expect(c['id']).to eq user.reload.cards.physical.last.id.to_s
      expect(c['status']).to eq 'issued'
    end
  end
end
