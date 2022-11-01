require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateCategory do
  let!(:account) { create :account, owners: [user, partner] }
  let(:user) { create(:user, :with_partner) }
  let(:partner) { user.partner }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(name: 'abc', grouping: 'spend')).to eq OpenStruct
             .new(
             category: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      it 'expects a present name' do
        expect(subject.resolve(name: '', grouping: 'spend')).to eq OpenStruct
             .new(
             category: nil,
             errors: [{ path: %w[attributes name], message: 'must be present' }]
           )
      end

      it 'expects a present grouping' do
        expect(subject.resolve(name: 'test', grouping: '')).to eq OpenStruct
             .new(
             category: nil,
             errors: [
               { path: %w[attributes grouping], message: 'must be present' }
             ]
           )
      end

      it 'expects the grouping to be valid' do
        expect(
          subject.resolve(name: 'test', grouping: 'spuds')
        ).to eq OpenStruct.new(
             category: nil,
             errors: [
               {
                 path: %w[attributes grouping],
                 message: 'must be one of spend, deposit, transfer'
               }
             ]
           )
      end

      it 'expects the provided team id to exist for the user' do
        team2 = create(:team)
        expect(
          subject.resolve(name: 'test', grouping: 'spend', team_id: team2.id)
        ).to eq OpenStruct.new(
             category: nil,
             errors: [
               { path: %w[attributes team], message: 'could not be found' }
             ]
           )
      end

      it 'wont create a duplicate category' do
        cat =
          Category.create!(
            name: 'test',
            grouping: 'spend',
            relationship_id: rel.id
          )
        expect(
          subject.resolve(name: 'test', grouping: 'spend')
        ).to eq OpenStruct.new(
             category: cat,
             errors: [
               { path: %w[attributes name], message: 'already exists in Spend' }
             ]
           )
      end

      it 'creates a new valid category' do
        response = subject.resolve(name: 'test', grouping: 'spend')
        expect(response.errors).to eq []
        expect(response.category.id).to_not eq nil
        expect(response.category.name).to eq 'test'
        expect(response.category.grouping).to eq 'spend'
        expect(response.category.hashtag).to eq '#Test'
        expect(response.category.relationship_id).to eq rel.id
        expect(response.category.custom).to eq true
      end

      it 'creates a category from a hashtag name' do
        response = subject.resolve(name: '#TestExpense', grouping: 'spend')
        expect(response.errors).to eq []
        expect(response.category.id).to_not eq nil
        expect(response.category.name).to eq 'test expense'
        expect(response.category.grouping).to eq 'spend'
        expect(response.category.hashtag).to eq '#TestExpense'
        expect(response.category.relationship_id).to eq rel.id
        expect(response.category.custom).to eq true
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation createCategory($input: CreateCategoryInput!) {
        createCategory(input: $input) {
          category {
            id
            name
            grouping
            hashtag
            relationshipId
            custom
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
            name: 'test',
            grouping: 'spend'
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      cat = response.data.dig('createCategory', 'category')
      expect(cat['id']).to_not eq nil
      expect(cat['name']).to eq 'test'
      expect(cat['grouping']).to eq 'spend'
      expect(cat['hashtag']).to eq '#Test'
      expect(cat['relationshipId']).to eq rel.id.to_s
      expect(cat['custom']).to eq true
    end
  end
end
