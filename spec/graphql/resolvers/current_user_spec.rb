require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::CurrentUser do
  let!(:user) { create(:user, seen_ftes: %w[savings]) }
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
        ).to eq nil
      end
    end

    context 'with an authenticated user' do
      it 'returns accounts a user has' do
        expect(subject.resolve).to eq user
      end
    end
  end

  describe 'integration' do
    let(:query_type) { 'currentUser' }
    let(:query_string) do
      <<-GRAPHQL
        query currentUser {
          currentUser {
            id
            accountApplications {
              id
            }
            completedOnboardingAt
            email
            firstName
            globalId
            lastName
            partner {
              id
              firstName
              lastName
              email
            }
            pendingPartnerFirstName
            pendingPartnerLastName
            pendingRelationshipStatus
            phoneNumber
            profile {
              city
              dateOfBirth
              individualAnnualIncome
              occupation
              payFrequency
              sourceOfIncome
              state
              streetAddress1
              streetAddress2
              zipcode
            }
            seenFtes
            userType
          }
        }
      GRAPHQL
    end

    context 'account type' do
      let(:response) { query(query_string, variables: {}, context: context) }

      it 'should return the expected response' do
        expect(response.data['currentUser']).to eq TypeMutators::User.present(
             user
           )
      end
    end
  end
end
