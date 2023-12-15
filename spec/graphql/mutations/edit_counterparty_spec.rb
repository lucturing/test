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

  let!(:counterparty) do
    create(:counterparty, creator_id: user.id, name: 'Hooah')
  end

  describe '#resolve' do
    it 'request an id' do
      expect { subject.resolve }.to raise_error ArgumentError
      expect { subject.resolve(id: counterparty.id) }.to_not raise_error
    end

    it 'returns an error response if the user isnt signed in' do
      response =
        described_class
          .new(object: nil, field: nil, context: {})
          .resolve(id: counterparty.id)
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

    context 'changing address' do
      let(:address) do
        {
          street_line_1: '456 Wow St.',
          street_line_2: 'Floor 1',
          city: 'Alabamer',
          state: 'AK',
          postal_code: '09876'
        }
      end
      it 'updates the address if provided' do
        subject.resolve(id: counterparty.id, address: address)
        expect(counterparty.reload.street_line_1).to eq '456 Wow St.'
        expect(counterparty.street_line_2).to eq 'Floor 1'
        expect(counterparty.city).to eq 'Alabamer'
        expect(counterparty.state).to eq 'AK'
        expect(counterparty.postal_code).to eq '09876'
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation editCounterparty($input: EditCounterpartyInput!) {
        editCounterparty(input: $input) {
          counterparty {
            id
            name
            scope
            address {
              streetLine1
              streetLine2
              city
              state
              postalCode
            }
          }
        }
      }
      GRAPHQL

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            id: counterparty.id,
            name: 'bogus',
            scope: 'shared',
            address: {
              streetLine1: '456 Wow St.',
              streetLine2: 'Floor 1',
              city: 'Alabamer',
              state: 'AK',
              postalCode: '09876'
            }
          }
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
      expect(cp['address']['streetLine1']).to eq '456 Wow St.'
      expect(cp['address']['streetLine2']).to eq 'Floor 1'
      expect(cp['address']['city']).to eq 'Alabamer'
      expect(cp['address']['state']).to eq 'AK'
      expect(cp['address']['postalCode']).to eq '09876'
    end
  end
end
