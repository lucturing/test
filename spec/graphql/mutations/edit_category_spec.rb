require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditCategory do
  let(:account) { create :account }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let!(:custom) do
    Category.create(name: 'custom', relationship_id: rel.id, custom: true)
  end
  let!(:custom2) do
    Category.create(name: 'custom2', relationship_id: rel.id, custom: true)
  end
  let!(:custom3) do
    Category.create(name: 'custom3', team_id: account.team.id, custom: true)
  end
  let!(:custom4) do
    Category.create(name: 'custom4', team_id: account.team.id, custom: true)
  end

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(id: custom.id, name: 'abc')).to eq OpenStruct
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
        expect(subject.resolve(name: '', id: custom.id)).to eq OpenStruct.new(
             category: nil,
             errors: [{ path: %w[attributes name], message: 'must be present' }]
           )
      end

      it 'wont edit and create a duplicate name for a relationship' do
        expect(
          subject.resolve(id: custom.id, name: custom2.name)
        ).to eq OpenStruct.new(
             category: nil,
             errors: [
               { path: %w[attributes name], message: 'has already been used' }
             ]
           )
      end

      it 'wont edit and create a duplicate name for a team' do
        expect(
          subject.resolve(id: custom3.id, name: custom4.name)
        ).to eq OpenStruct.new(
             category: nil,
             errors: [
               { path: %w[attributes name], message: 'has already been used' }
             ]
           )
      end

      it 'returns the correct error for a bad id' do
        expect(subject.resolve(id: 1234, name: 'bad')).to eq OpenStruct.new(
             category: nil,
             errors: [{ path: %w[attributes id], message: "can't be found" }]
           )
      end

      it 'returns the correct error when editing a non custom' do
        expect(
          subject.resolve(id: Category.for_user(user).first, name: 'nope')
        ).to eq OpenStruct.new(
             category: nil,
             errors: [{ path: %w[attributes id], message: "can't be edited" }]
           )
      end

      it 'updates the category' do
        response = subject.resolve(id: custom.id, name: 'test')
        expect(response.errors).to eq []
        expect(response.category.id).to eq custom.id
        expect(response.category.name).to eq 'test'
        expect(response.category.grouping).to eq 'spend'
        expect(response.category.hashtag).to eq '#Test'
        expect(response.category.relationship_id).to eq rel.id
        expect(response.category.custom).to eq true
      end

      it 'updates a category from a hashtag name' do
        response = subject.resolve(id: custom.id, name: '#TestExpense')
        expect(response.errors).to eq []
        expect(response.category.id).to eq custom.id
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
      mutation editCategory($input: EditCategoryInput!) {
        editCategory(input: $input) {
          category {
            id
            name
            grouping
            hashtag
            relationshipId
            teamId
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
            id: custom.id.to_s,
            name: 'test'
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      cat = response.data.dig('editCategory', 'category')
      expect(cat['id']).to eq custom.id.to_s
      expect(cat['name']).to eq 'test'
      expect(cat['grouping']).to eq 'spend'
      expect(cat['hashtag']).to eq '#Test'
      expect(cat['relationshipId']).to eq rel.id.to_s
      expect(cat['custom']).to eq true
    end
  end
end
