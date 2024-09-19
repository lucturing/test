require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::SubmitAccountApplication, :include_vault_client do
  let!(:bank) { create :bank }
  let(:user) { create(:user, :with_profile) }
  let(:partner) { create(:user) }
  let!(:relationship) do
    Relationship.create_couple(user:, partner:)
  end
  let!(:upa) do
    create(:person_application,
           kyc_status: PersonApplication::APPROVED_STATUS,
           kyc_model: Alloy::Utils::ZETA_JOURNEY_V1, user:,
           external_id: '1234')
  end
  let!(:ppa) do
    create(:person_application,
           kyc_status: PersonApplication::APPROVED_STATUS,
           kyc_model: Alloy::Utils::ZETA_JOURNEY_V1,
           user: partner, external_id: '1235')
  end
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve).to eq OpenStruct.new(
          account_application: nil,
          errors: [
            { path: %w[attributes user], message: 'must be signed in' }
          ],
          onboarding_status: nil
        )
      end
    end

    context 'with an authenticated user' do
      context 'that has a TP id' do
        it 'returns the expected response if the user already has a pending account app' do
          app = create(:account_application)
          app.update(person_applications: [upa, ppa])
          user.update(onboarding_status: 'pending_partner')
          expect(subject.resolve).to eq OpenStruct.new(
            account_application: app,
            errors: [],
            onboarding_status: 'pending_partner'
          )
        end
      end

      context 'with an account_type of "joint"' do
        it 'uses the correct submitter' do
          expect(AccountApplications::Creators::Standard).to receive(:new)
            .with(
              person_applications: [
                user.last_person_application,
                user.onboarding_partner.last_person_application
              ],
              team_id: nil,
              account_type: 'joint',
              kyc_model: Alloy::Utils::ZETA_JOURNEY_V1
            )
            .and_call_original

          expect(subject.resolve).to have_attributes(
            account_application: a_kind_of(AccountApplication),
            errors: [],
            onboarding_status: User::ONBOARDING_STATUSES[:completed]
          )
        end
      end

      context 'with an account_type of "individual"' do
        it 'uses the correct submitter' do
          expect(AccountApplications::Creators::Standard).to receive(:new)
            .with(
              person_applications: [user.last_person_application],
              team_id: nil,
              account_type: 'individual',
              kyc_model: Alloy::Utils::ZETA_JOURNEY_V1
            )
            .and_call_original

          expect(
            subject.resolve(account_type: 'individual')
          ).to have_attributes(
            account_application: a_kind_of(AccountApplication),
            errors: [],
            onboarding_status: User::ONBOARDING_STATUSES[:completed]
          )
        end

        context 'when the user does not have an onboarding partner' do
          it 'does not explode' do
            relationship.destroy!
            expect(AccountApplications::Creators::Standard).to receive(:new)
              .with(
                person_applications: [user.last_person_application],
                team_id: nil,
                account_type: 'individual',
                kyc_model: Alloy::Utils::ZETA_JOURNEY_V1
              )
              .and_call_original

            expect(
              subject.resolve(account_type: 'individual')
            ).to have_attributes(
              account_application: a_kind_of(AccountApplication),
              errors: [],
              onboarding_status: User::ONBOARDING_STATUSES[:completed]
            )
          end
        end
      end

      context 'with a user that has been KYC-denied before' do
        before { user.update(kyc_application_denied_at: Time.current) }

        it 'returns the expected error' do
          expect(subject.resolve).to eq OpenStruct.new(
            account_application: nil,
            errors: [
              {
                path: %w[attributes user],
                message: 'unable to submit application'
              }
            ],
            onboarding_status: nil
          )
        end
      end

      context 'with a household ID' do
        context 'when the user has no household' do
          it 'works as expected' do
            expect(AccountApplications::Creators::Standard).to receive(:new)
              .with(
                person_applications: [
                  user.last_person_application,
                  user.onboarding_partner.last_person_application
                ],
                team_id: nil,
                account_type: 'joint',
                kyc_model: Alloy::Utils::ZETA_JOURNEY_V1
              )
              .and_call_original

            expect(subject.resolve).to have_attributes(
              account_application: a_kind_of(AccountApplication),
              errors: [],
              onboarding_status: User::ONBOARDING_STATUSES[:completed]
            )
          end
        end

        context 'when the household has open account slots' do
          let(:household) { create :household, members: [user] }
          let(:team) { create :team, household: }
          let!(:existing_account) do
            create(:account, :individual, team:, owners: [user])
          end

          it 'works as expected' do
            expect(AccountApplications::Creators::Standard).to receive(:new)
              .with(
                person_applications: [
                  user.last_person_application,
                  user.onboarding_partner.last_person_application
                ],
                team_id: team.id,
                account_type: 'joint',
                kyc_model: Alloy::Utils::ZETA_JOURNEY_V1
              )
              .and_call_original

            expect(subject.resolve).to have_attributes(
              account_application: a_kind_of(AccountApplication),
              errors: [],
              onboarding_status: User::ONBOARDING_STATUSES[:completed]
            )
          end
        end

        context 'when the household has no open account slots' do
          let(:household) { create :household, members: [user] }
          let!(:team) { create :team, household:, members: [user] }
          let!(:existing_accounts) do
            create_list :account, 2, team:
          end

          it 'returns the expected error' do
            expect(subject.resolve).to eq OpenStruct.new(
              account_application: nil,
              errors: [
                { path: %w[attributes household],
                  message: 'Maximum number of accounts reached' }
              ],
              onboarding_status: nil
            )
          end
        end
      end

      context 'with a team ID' do
        let(:team) { create :team, members: [user] }

        it 'passes that ID along to the new account application' do
          expect(AccountApplications::Creators::Standard).to receive(:new)
            .with(
              person_applications: [
                user.last_person_application,
                user.onboarding_partner.last_person_application
              ],
              team_id: team.id,
              account_type: 'joint',
              kyc_model: Alloy::Utils::ZETA_JOURNEY_V1
            )
            .and_call_original

          response = subject.resolve(team_id: team.id)

          expect(subject.resolve).to have_attributes(
            account_application: a_kind_of(AccountApplication),
            errors: [],
            onboarding_status: User::ONBOARDING_STATUSES[:completed]
          )
          expect(response.account_application).to have_attributes(team:)
        end
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation submitAccountApplication($input: SubmitAccountApplicationInput!) {
        submitAccountApplication(input: $input) {
          accountApplication {
            id
            status
          }
          onboardingStatus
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
            account_type: 'joint'
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      expect(AccountApplications::Creators::Standard).to receive(:new)
        .with(
          person_applications: [
            user.last_person_application,
            user.onboarding_partner.last_person_application
          ],
          team_id: nil,
          account_type: 'joint',
          kyc_model: Alloy::Utils::ZETA_JOURNEY_V1
        )
        .and_call_original

      expect(
        response.data.dig(
          'submitAccountApplication',
          'accountApplication',
          'id'
        )
      ).to be_present
      expect(
        response.data.dig('submitAccountApplication', 'onboardingStatus')
      ).to eq 'completed'
      expect(response.data.dig('submitAccountApplication', 'errors')).to eq []
    end
  end
end
