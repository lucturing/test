require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::CurrentUser do
  let!(:user) { create(:user, seen_ftes: %w[savings]) }
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  before do
    allow_any_instance_of(User).to receive(
      :temporary_auth_token
    ).and_return SecureRandom.hex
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
            referralLinks {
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
            automationPlusPricing
            physicalCards {
              id
            }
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
            features
            waitlists
            infoChangeRequestId
            canApplyForAccount
            zetaTeamMember
            zetaTag
          }
        }
      GRAPHQL
    let(:response) { query(query_string, variables: {}, context: context) }
    let(:profile) { user.profile }
    let!(:test) { create :product_test_assignment, participant: user }
    let!(:waitlist) do
      create :waitlist, name: 'personal_account', users: [user]
    end

    context 'with an account application in manual review' do
      let!(:pa) do
        create :person_application, user: user, awaiting_documentation: true
      end
      let!(:aa) do
        obj =
          create :account_application, status: Treasury::Utils::MANUAL_REVIEW
        obj.update(person_applications: [pa])
        obj
      end

      it 'returns the correct value for awaitingDocumentation' do
        expect(response.data['currentUser']['awaitingDocumentation']).to eq(
          true
        )
      end
    end

    context 'with physical and virtual cards' do
      let!(:active_card) do
        create :card, user: user, status: 'active', created_at: 6.months.ago
      end
      let!(:other_card) { create :card, user: user, created_at: 1.day.ago }
      let!(:virtual_card) do
        create :card, modality: :virtual, user: user, created_at: 1.day.ago
      end

      it 'returns the correct information' do
        expect(
          response.data['currentUser']['physicalCards']
        ).to contain_exactly(
          { 'id' => active_card.id.to_s },
          { 'id' => other_card.id.to_s }
        )
      end
    end

    context 'with user-level features' do
      let!(:user_feature) { create :user_feature }
      let!(:user_feature_access) do
        create :feature_access,
               feature: user_feature,
               owner: user,
               activated_at: Time.current
      end

      it 'returns the correct information' do
        expect(response.data['currentUser']['features']).to match_array(
          [user_feature.name]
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

    it 'should return the expected response' do
      user.update(preferences: { foo: 'bar' })
      expect_any_instance_of(User).to receive(
        :temporary_auth_token
      ).and_return 'abc123'
      expect(response.data['currentUser']).to eq(
        {
          'accountApplications' => [],
          'awaitingDocumentation' => false,
          'completedOnboardingAt' => user.completed_onboarding_at&.iso8601,
          'email' => user.email,
          'firstName' => user.first_name,
          'legalFirstName' => user.legal_first_name,
          'globalId' => user.global_id,
          'id' => user.id.to_s,
          'lastName' => user.last_name,
          'partner' =>
            if user.onboarding_partner
              TypeMutators::User.present(user.onboarding_partner)
            else
              nil
            end,
          'pendingPartnerFirstName' => user.pending_partner_first_name,
          'pendingPartnerLastName' => user.pending_partner_last_name,
          'pendingRelationshipStatus' => user.pending_relationship_status,
          'physicalCards' => [],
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
          'referralLinks' => [],
          'userType' => user.user_type,
          'waitlists' => ['personal_account'],
          'seenFtes' => user.seen_ftes,
          'teamName' => nil,
          'temporaryAuthToken' => 'abc123',
          'fboOptInStatus' => nil,
          'fboPendingMigration' => nil,
          'requiresFboMigration' => nil,
          'zetaOnboardingStatus' => 'primary_onboarding_incomplete',
          'zetaAnniversary' => nil,
          'activeProductTests' => [
            { 'name' => test.product_test.name, 'variant' => test.variant }
          ],
          'features' => [],
          'infoChangeRequestId' => nil,
          'canApplyForAccount' => true,
          'zetaTeamMember' => false,
          'automationPlusPricing' => {
            joint: {
              monthly_price_in_cents: 999,
              yearly_price_in_cents: 83_88,
              yearly_discount_percentage: 30,
              yearly_price_per_month: 6_99
            },
            individual: {
              monthly_price_in_cents: 499,
              yearly_price_in_cents: 41_88,
              yearly_discount_percentage: 30,
              yearly_price_per_month: 3_49
            }
          },
          'zetaTag' => nil
        }
      )
    end
  end
end
