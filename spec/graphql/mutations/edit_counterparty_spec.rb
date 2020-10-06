require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditCounterparty do
  let!(:user) { create(:user) }
  let!(:partner) { create(:user) }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:counterparty) do
    create(:counterparty, creator_id: user.id, name: 'Hooah')
  end

  before do
    AccessibleCounterparty.create(
      user: user, counterparty: counterparty, added_by_id: user.id
    )
  end

  describe '#resolve' do
    it 'request an id' do
      expect { subject.resolve }.to raise_error ArgumentError
      expect { subject.resolve(id: counterparty.id) }.to_not raise_error
    end

    it 'returns an error response if the user isnt signed in' do
      response =
        described_class.new(object: nil, field: nil, context: {}).resolve(
          id: counterparty.id
        )
      expect(response.counterparty).to be_nil
      expect(response.errors).to eq [
           { path: %w[attributes user], message: 'must be signed in' }
         ]
    end

    it 'returns an error response if the id cant be found' do
      expect(subject.resolve(id: 1234).errors).to eq [
           { path: %w[attributes id], message: 'could not be found' }
         ]
    end

    it 'returns an error response if the id isnt accessible to the current user' do
      user.accessible_counterparties.destroy_all
      expect(subject.resolve(id: counterparty.id).errors).to eq [
           { path: %w[attributes id], message: 'could not be found' }
         ]
    end

    context 'changing name' do
      it 'updates the name if provided' do
        expect(counterparty.name).to_not eq 'bogus'
        subject.resolve(id: counterparty.id, name: 'bogus')
        expect(counterparty.reload.name).to eq 'bogus'
      end

      it 'doesnt update the name if its empty' do
        expect(counterparty.name).to_not eq ''
        subject.resolve(id: counterparty.id, name: 'bogus')
        expect(counterparty.reload.name).to_not eq ''
      end

      it 'doesnt update the name if nil is passed' do
        expect(counterparty.name).to_not eq nil
        subject.resolve(id: counterparty.id, name: nil)
        expect(counterparty.reload.name).to_not eq nil
      end
    end

    context 'changing scope' do
      it 'updates the scope if provided' do
        expect(counterparty.scope).to_not eq 'bogus'
        subject.resolve(id: counterparty.id, scope: 'bogus')
        expect(counterparty.reload.scope).to eq 'bogus'
      end

      it 'doesnt update the scope if its empty' do
        expect(counterparty.scope).to_not eq ''
        subject.resolve(id: counterparty.id, scope: 'bogus')
        expect(counterparty.reload.scope).to_not eq ''
      end

      it 'doesnt update the scope if nil is passed' do
        expect(counterparty.scope).to_not eq nil
        subject.resolve(id: counterparty.id, scope: nil)
        expect(counterparty.reload.scope).to_not eq nil
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) do
      <<-GRAPHQL
      mutation editCounterparty($input: EditCounterpartyInput!) {
        editCounterparty(input: $input) {
          counterparty {
            id
            name
            scope
          }
        }
      }
      GRAPHQL
    end

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: { id: counterparty.id, name: 'bogus', scope: 'shared' }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      cp = response.data.dig('editCounterparty', 'counterparty')
      expect(cp).to be_present
      expect(cp['id']).to eq counterparty.id.to_s
      expect(cp['name']).to eq 'bogus'
      expect(cp['scope']).to eq 'shared'
    end
  end
end
