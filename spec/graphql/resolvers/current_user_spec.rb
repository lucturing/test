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
      it 'returns the user' do
        expect(subject.resolve).to eq user
      end
    end
  end

  describe 'integration' do
    let!(:team) { create :team, members: [user] }
    let(:query_type) { 'currentUser' }
    let(:query_string) { <<-GRAPHQL }
        query currentUser {
          currentUser {
            id
            accountApplications {
              id
            }
            referral {
              shareUrl
              referrerPayoutInCents
              maxPayoutInCents
            }
            awaitingDocumentation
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
              editable
              dec2021AttestationAt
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
            activeProductTests {
              name
              variant
            }
          }
        }
      GRAPHQL
    let(:response) { query(query_string, variables: {}, context: context) }
    let(:profile) { user.profile }
    let!(:test) { create :product_test_assignment, participant: user }

    context 'with an account application in manual review' do
      let!(:pa) do
        create :person_application, user: user, awaiting_documentation: true
      end
      let!(:aa) do
        create :account_application,
               person_application_ids: [pa.id],
               status: Treasury::Utils::MANUAL_REVIEW
      end

      it 'returns the correct value for awaitingDocumentation' do
        expect(response.data['currentUser']['awaitingDocumentation']).to eq(
          true
        )
      end
    end

    context 'with an active referral link' do
      let!(:link) { create :referral_link, owner: user }

      it 'returns the correct information' do
        expect(response.data['currentUser']['referral']).to eq(
          {
            'maxPayoutInCents' =>
              link.referral_offer.max_referrer_payout_in_cents,
            'referrerPayoutInCents' =>
              link.referral_offer.referrer_payout_in_cents,
            'shareUrl' => link.share_url
          }
        )
      end
    end

    context 'with a complete FBO migration' do
      let(:old_account) { create :account, :miser, owners: [user] }
      let(:new_account) { create :account, owners: [user] }
      let!(:migration) do
        create :fbo_pending_migration, account: old_account, user: user
      end

      context 'with open miser account' do
        it 'returns the correct status' do
          expect(response.data['currentUser']['fboOptInStatus']).to eq(
            'unstarted'
          )
        end
      end

      context 'with a closed miser account' do
        before { old_account.update!(closed_at: Time.current) }

        it 'returns nil' do
          expect(response.data['currentUser']['fboOptInStatus']).to be nil
        end
      end
    end

    it 'should return the expected response' do
      user.update(preferences: { foo: 'bar' })
      expect_any_instance_of(PfmUser).to receive(
        :temporary_auth_token
      ).and_return 'abc123'
      expect(response.data['currentUser']).to eq(
        {
          'accountApplications' => [],
          'awaitingDocumentation' => false,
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
          'profile' => {
            'city' => profile.city,
            'dateOfBirth' => profile.date_of_birth&.iso8601,
            'individualAnnualIncome' => profile.individual_annual_income,
            'occupation' => profile.occupation,
            'payFrequency' => profile.pay_frequency,
            'sourceOfIncome' => profile.source_of_income,
            'state' => profile.state,
            'streetAddress1' => profile.street_address_1,
            'streetAddress2' => profile.street_address_2,
            'zipcode' => profile.zipcode,
            'editable' => true,
            'dec2021AttestationAt' => nil
          },
          'referral' => nil,
          'userType' => user.user_type,
          'seenFtes' => user.seen_ftes,
          'teamName' => nil,
          'temporaryAuthToken' => 'abc123',
          'fboOptInStatus' => nil,
          'fboPendingMigration' => nil,
          'requiresFboMigration' => false,
          'zetaOnboardingStatus' => 'primary_onboarding_incomplete',
          'zetaAnniversary' => nil,
          'activeProductTests' => [
            { 'name' => test.product_test.name, 'variant' => test.variant }
          ]
        }
      )
    end
  end
end
