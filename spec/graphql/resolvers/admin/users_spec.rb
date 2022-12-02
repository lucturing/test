require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::Users do
  let(:admin) { create(:admin) }
  let!(:bob) do
    create :user,
           pfm_user:
             create(
               :pfm_user,
               first_name: 'Bob',
               last_name: 'Bobberson',
               email: 'bobs@email.com'
             )
  end
  let!(:carl) do
    create :user,
           pfm_user:
             create(
               :pfm_user,
               first_name: 'Carl',
               last_name: 'Carlovski',
               email: 'carl@aol.com'
             )
  end
  let!(:dave) do
    create :user,
           pfm_user:
             create(
               :pfm_user,
               first_name: 'Dave',
               last_name: 'Davison',
               email: 'dave@davids.on'
             )
  end

  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:context) { { current_admin: nil } }

      it 'returns an empty response' do
        expect(subject.resolve).to have_attributes(
          users: [],
          page_count: 1,
          user_count: 0
        )
      end
    end

    context 'with an authenticated user' do
      it 'returns all users without search params' do
        expect(subject.resolve).to have_attributes(
          users: a_collection_containing_exactly(bob, carl, dave),
          page_count: 1,
          users_count: 3
        )
      end

      it 'returns the total user count' do
        response = subject.resolve
        expect(response[:users_count]).to eq [bob, carl, dave].count
      end

      context 'search' do
        it 'calls the user finder service' do
          expect(::Users::Finder).to receive(:new)
            .with(search_criteria: 'bob')
            .and_call_original
          subject.resolve(search: 'bob')
        end

        it 'doesnt call the user finder service if no search criteria' do
          expect(::Users::Finder).not_to receive(:new)
          subject.resolve
        end
      end
    end
  end

  describe '#integration' do
    let(:query_string) { <<-GRAPHQL }
        query adminUsers($search: String) {
          adminUsers(search: $search) {
            users {
              id
              firstName
              lastName
              pushNewCharges
              pushPartnerAlerts
              pushBalanceUpdates
            }
            pageCount
            usersCount
          }
        }
     GRAPHQL

    context 'user type' do
      let(:response) do
        query(query_string, variables: { search: 'bob' }, context: context)
      end

      it 'returns all users named bob' do
        expect(response.data['adminUsers']['users']).to eq(
          [
            {
              'id' => bob.id.to_s,
              'firstName' => bob.first_name,
              'lastName' => bob.last_name,
              'pushPartnerAlerts' => false,
              'pushNewCharges' => false,
              'pushBalanceUpdates' => false
            }
          ]
        )
      end

      it 'returns the total user count and page count' do
        expect(response.data['adminUsers']).to include(
          'pageCount' => 1,
          'usersCount' => 1
        )
      end

      it 'returns an empty array for errors' do
        expect(response.errors).to be_nil
      end
    end
  end
end
