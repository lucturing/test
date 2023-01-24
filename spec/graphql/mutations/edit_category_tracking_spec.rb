require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditCategoryTracking do
  let(:user) { create(:user, :with_partner, :with_account) }
  let(:team) { user.accounts.first.team }

  let!(:custom) do
    Category.create(name: 'custom', team_id: team.id, custom: true)
  end

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(
          subject.resolve(id: custom.id, amount_in_cents: 100, scope: 'month')
        ).to eq OpenStruct.new(
             category: nil,
             category_tracking: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      it 'returns an error if it cant be found' do
        expect(
          subject.resolve(id: '1234', amount_in_cents: 100, scope: 'month')
        ).to eq OpenStruct.new(
             category: nil,
             category_tracking: nil,
             errors: [
               { path: %w[attributes id], message: 'could not be found' }
             ]
           )
      end

      context 'existing category tracking' do
        let!(:tracking) do
          custom.category_trackings.create(
            scope: 'month',
            amount_in_cents: 500,
            creator: user,
            last_editor: user.onboarding_partner
          )
        end

        it 'updates the existing tracking' do
          expect(
            subject.resolve(id: custom.id, amount_in_cents: 100, scope: 'month')
          ).to eq OpenStruct.new(
               category: custom,
               errors: [],
               category_tracking: tracking.reload
             )
          expect(tracking.reload.amount_in_cents).to eq 100
          expect(tracking.creator).to eq user
          expect(tracking.last_editor).to eq user
        end
      end

      context 'non-existing category tracking' do
        it 'creates a new tracking' do
          expect(custom.category_trackings.count).to eq 0
          d =
            subject.resolve(id: custom.id, amount_in_cents: 100, scope: 'month')
          expect(d.category).to eq custom
          expect(d.errors).to eq []
          expect(custom.reload.category_trackings.count).to eq 1
          tracking = custom.category_trackings.first
          expect(tracking.amount_in_cents).to eq 100
          expect(tracking.scope).to eq 'month'
          expect(tracking.creator).to eq user
          expect(tracking.last_editor).to eq user
        end
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation editCategoryTracking($input: EditCategoryTrackingInput!) {
        editCategoryTracking(input: $input) {
          category {
            id
            name
            grouping
            hashtag
            relationshipId
            custom
            categoryTrackings {
              id
              amountInCents
              scope
            }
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
            id: custom.id.to_s,
            amount_in_cents: 100,
            scope: 'month'
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      cat = response.data.dig('editCategoryTracking', 'category')
      expect(cat['id']).to eq custom.id.to_s
      expect(cat['categoryTrackings'][0]['amountInCents']).to eq 100
      expect(cat['categoryTrackings'][0]['scope']).to eq 'month'
    end
  end
end
