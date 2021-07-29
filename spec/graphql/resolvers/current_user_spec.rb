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
    let!(:team) { create :team, members: [user] }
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
            legalFirstName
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
            preferences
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
            teamName
            temporaryAuthToken
            userType

            fboPendingMigration {
              id
              city
            }
            fboOptInStatus
            requiresFboMigration
            zetaOnboardingStatus
            zetaAnniversary
          }
        }
      GRAPHQL
    end

    context 'account type' do
      let(:response) { query(query_string, variables: {}, context: context) }

      it 'should return the expected response' do
        user.update(preferences: { foo: 'bar' })
        expect_any_instance_of(PfmUser).to receive(
          :temporary_auth_token
        ).and_return 'abc123'
        expect(response.data['currentUser']).to eq(
          {
            'accountApplications' => [],
            'completedOnboardingAt' => user.completed_onboarding_at&.iso8601,
            'email' => user.email,
            'firstName' => user.first_name,
            'legalFirstName' => user.profile.legal_first_name,
            'globalId' => user.global_id,
            'id' => user.id.to_s,
            'lastName' => user.last_name,
            'partner' =>
              user.partner ? TypeMutators::User.present(user.partner) : nil,
            'pendingPartnerFirstName' => user.pending_partner_first_name,
            'pendingPartnerLastName' => user.pending_partner_last_name,
            'pendingRelationshipStatus' => user.pending_relationship_status,
            'phoneNumber' => user.phone_number,
            'preferences' => { foo: 'bar' }.to_json,
            'profile' => TypeMutators::Profile.present(user.profile),
            'userType' => user.user_type,
            'seenFtes' => user.seen_ftes,
            'teamName' => nil,
            'temporaryAuthToken' => 'abc123',
            'fboOptInStatus' => nil,
            'fboPendingMigration' => nil,
            'requiresFboMigration' => false,
            'zetaOnboardingStatus' => 'primary_onboarding_incomplete',
            'zetaAnniversary' => nil
          }
        )
      end
    end
  end
end
