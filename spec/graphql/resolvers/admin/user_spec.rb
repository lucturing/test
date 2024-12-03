require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::User do
  let(:admin) { create(:admin) }
  let!(:user) { create :user, :with_partner }
  let!(:partner) { user.onboarding_partner }

  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { { current_admin: nil } }

      it 'returns an empty response' do
        expect(subject.resolve(id: user.id)).to be_nil
      end
    end

    context 'with an authenticated user' do
      let(:ctx) { { current_admin: admin } }

      it 'returns the specified user' do
        obj = subject.resolve(id: user.id)
        expect(obj).to have_attributes(
          id: user.id,
          onboarding_partner: an_object_having_attributes(id: partner.id)
        )
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query adminUser($id: ID!) {
          adminUser(id: $id) {
            id
            accountApplications {
              id
            }
            activeCardLimitOverride
            personApplications {
              id
              awaitingDocumentation
              documentationConversationId
            }
            accounts {
              id
            }
            activeProductTests {
              name
            }
            cardIssueRecords {
              id
            }
            completedOnboardingAt
            concierge {
              id
            }
            counterparties {
              id
            }
            cohort {
              name
            }
            deviceTokens {
              id
            }
            email
            features
            firstName
            firstNameUpdatedAt
            legalFirstName
            internalStatus
            invitations {
              id
            }
            isCab
            lastName
            lockedAt
            lastAppVersion
            partner {
              id
            }
            pendingPartnerFirstName
            pendingPartnerLastName
            pendingRelationshipStatus
            phoneNumber
            pushBalanceUpdates
            pushNewCharges
            pushPartnerAlerts
            profile {
              id
            }
            relationships {
              id
            }
            goals {
              id
            }
            teamName
            teams {
              id
            }
            userType
            zetaAnniversary
            addressUpdatedAt
            createdAt
            anniversary
            streetAddressOne
            streetAddressTwo
            city
            state
            zipcode
            mailingStreetAddressOne
            mailingStreetAddressTwo
            mailingCity
            mailingState
            mailingZipcode
            ssnLastFour
            dateOfBirth
            existingPfm
            hasBills
            taxFilings {
              id
            }
          }
        }
    GRAPHQL
    let(:response) do
      query(query_string, variables: { id: user.id }, context: ctx)
    end
    let(:ctx) { { current_admin: admin } }

    it 'returns the specified user' do
      Timecop.freeze do
        expect(response.data['adminUser']).to eq(
          'accountApplications' => [],
          'accounts' => [],
          'activeCardLimitOverride' => User::CARD_MAX,
          'activeProductTests' => [],
          'addressUpdatedAt' => nil,
          'anniversary' => nil,
          'cardIssueRecords' => [],
          'city' => nil,
          'cohort' => nil,
          'completedOnboardingAt' => nil,
          'concierge' => nil,
          'counterparties' => [],
          'createdAt' => user.created_at.iso8601,
          'dateOfBirth' => nil,
          'deviceTokens' => [],
          'email' => user.email,
          'existingPfm' => false,
          'features' => [],
          'firstName' => user.first_name,
          'firstNameUpdatedAt' => nil,
          'goals' => [],
          'hasBills' => false,
          'id' => user.id.to_s,
          'internalStatus' => 'incomplete',
          'invitations' => [],
          'isCab' => false,
          'lastAppVersion' => nil,
          'lastName' => user.last_name,
          'legalFirstName' => nil,
          'lockedAt' => nil,
          'mailingCity' => nil,
          'mailingState' => nil,
          'mailingStreetAddressOne' => nil,
          'mailingStreetAddressTwo' => nil,
          'mailingZipcode' => nil,
          'partner' => {
            'id' => partner.id.to_s
          },
          'pendingPartnerFirstName' => nil,
          'pendingPartnerLastName' => nil,
          'pendingRelationshipStatus' => nil,
          'personApplications' => [],
          'phoneNumber' => user.phone_number,
          'profile' => {
            'id' => user.profile.id.to_s
          },
          'pushBalanceUpdates' => false,
          'pushNewCharges' => false,
          'pushPartnerAlerts' => false,
          'relationships' => [{ 'id' => user.relationships.first.id.to_s }],
          'ssnLastFour' => nil,
          'state' => nil,
          'streetAddressOne' => nil,
          'streetAddressTwo' => nil,
          'taxFilings' => [],
          'teamName' => nil,
          'teams' => [],
          'userType' => 'primary',
          'zetaAnniversary' => nil,
          'zipcode' => nil
        )
      end
    end

    context 'with account and person applications' do
      let(:query_string) { <<-GRAPHQL }
        query adminUser($id: ID!) {
          adminUser(id: $id) {
            accountApplications {
              id
              personApplicationIds
              kycModel
              finalDecisionedAt
              manualReviewMailersSentAt
              updatedAt
              createdAt
            }
            personApplications {
              id
              alloyEntityToken
              kycModel
              kycStatus
              kycedAt
              submittedAt
              initialKycStatus
              kycEvaluationToken
              invalidatedAt
              accountApplicationIds
              awaitingDocumentation
              documentationConversationId
            }
          }
        }
      GRAPHQL

      let!(:person_application) do
        create(
          :person_application,
          user:,
          account_applications: [account_application]
        )
      end
      let!(:account_application) { create(:account_application) }

      it 'returns the correct data' do
        puts response.errors unless response.errors.blank?
        expect(response.data['adminUser']).to include(
          'accountApplications' => [
            {
              'createdAt' => account_application.created_at.iso8601,
              'finalDecisionedAt' => nil,
              'id' => account_application.id.to_s,
              'kycModel' => 'zeta_alloy',
              'manualReviewMailersSentAt' => nil,
              'personApplicationIds' => [person_application.id.to_s],
              'updatedAt' => account_application.updated_at.iso8601
            }
          ],
          'personApplications' => [
            {
              'accountApplicationIds' => [account_application.id.to_s],
              'alloyEntityToken' => nil,
              'awaitingDocumentation' => false,
              'documentationConversationId' => nil,
              'id' => person_application.id.to_s,
              'initialKycStatus' => nil,
              'invalidatedAt' => nil,
              'kycEvaluationToken' => nil,
              'kycModel' => 'tp_alloy',
              'kycStatus' => nil,
              'kycedAt' => nil,
              'submittedAt' => nil
            }
          ]
        )
      end
    end
  end
end
