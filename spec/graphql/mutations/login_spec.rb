require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Login do
  let(:identity_id) { SecureRandom.uuid }
  let(:user) { create(:user, identity_id: identity_id) }
  let!(:dr) { user.device_registrations.create(duuid: 'disphone') }
  let(:identity) do
    OpenStruct.new(
      id: identity_id,
      email: user.email,
      first_name: user.first_name,
      last_name: user.last_name,
      phone_number: user.phone_number,
      auth_token: SecureRandom.hex
    )
  end
  let(:mock_good_response) do
    allow(Heimdall::Session).to receive(:create).and_return(
      OpenStruct.new(
        data:
          identity.tap { |i|
            i.error = []
            i
          }
      )
    )
  end

  let(:mock_failed_response) do
    allow(Heimdall::Session).to receive(:create).and_return(
      OpenStruct.new(data: OpenStruct.new(error: ['invalid email or password']))
    )
  end

  before do
    allow_any_instance_of(User).to receive(:auth_token).and_return(
      identity.auth_token
    )
  end

  context 'with a valid identity' do
    let(:ctx) { {} }
    let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

    context 'valid password' do
      before { mock_good_response }

      it 'should return an auth token' do
        resp =
          subject.resolve(
            email: user.email,
            password: 'P@ssw0rd',
            duuid: 'disphone'
          )
        expect(resp[:token]).to eq identity.auth_token
      end

      context 'referral token is present in cookies' do
        let(:log) { create :referral_log }
        let(:ctx) { { cookies: { 'ZJCReferrerToken' => log.token } } }

        it 'associates the user with the referral link' do
          expect {
            subject.resolve(
              email: user.email,
              password: 'P@ssw0rd',
              duuid: 'disphone'
            )
          }.to change { log.reload.referred_user }.from(nil).to(user)
        end
      end

      context 'referral token is present in params' do
        let(:log) { create :referral_log }

        it 'associates the user with the referral link' do
          expect {
            subject.resolve(
              email: user.email,
              password: 'P@ssw0rd',
              referrer_token: log.token,
              duuid: 'disphone'
            )
          }.to change { log.reload.referred_user }.from(nil).to(user)
        end
      end

      context 'when device is not recognized as belonging to this user and the user has finished onboarding' do
        let(:pa) { create(:person_application, user: user) }
        let!(:aa) do
          create(:account_application).tap do |a|
            a.update(person_applications: [pa])
          end
        end
        it 'requires 2fa login before proceeding' do
          resp =
            subject.resolve(
              email: user.email,
              password: 'P@ssw0rd',
              duuid: 'new_duuid',
              app_version: '1.0.0'
            )
          expect(resp[:user].id).to eq(user.id)
          expect(resp[:token]).to eq nil
          expect(resp[:errors]).to eq []
          expect(resp[:requires_2fa]).to be true
        end
      end

      context 'when failed login info exists' do
        let(:nowish) { Time.current.beginning_of_minute }
        context 'login_locked_at is < 30 minutes ago' do
          before do
            user.update(
              failed_login_count: 5,
              login_locked_at: nowish - 20.minutes,
              first_recent_failed_login_at: nowish - 40.minutes
            )
          end

          it 'should not return an auth token' do
            resp = subject.resolve(email: user.email, password: 'P@ssw0rd')
            expect(resp.token).to eq nil
            expect(resp.login_unlocks_at).to eq nowish + 10.minutes
            expect(resp.requires_2fa).to eq false
            expect(resp.errors).to eq [
                 {
                   path: %w[attributes login],
                   message: 'Has been temporarily disabled'
                 }
               ]
          end
        end

        context 'login_locked_at is > 30 minutes ago' do
          before do
            user.update(
              failed_login_count: 5,
              login_locked_at: Time.current - 31.minutes,
              first_recent_failed_login_at: Time.current - 40.minutes
            )
          end

          it 'should clear any failed login attributes from User model' do
            expect do
              subject.resolve(
                email: user.email,
                password: 'P@ssw0rd',
                duuid: 'disphone'
              )
            end.to change {
              user.reload.slice(
                :failed_login_count,
                :login_locked_at,
                :first_recent_failed_login_at
              )
            }.to(
              'failed_login_count' => 0,
              'login_locked_at' => nil,
              'first_recent_failed_login_at' => nil
            )
          end

          it 'should return an auth token with the encoded pfm user ID' do
            resp =
              subject.resolve(
                email: user.email,
                password: 'P@ssw0rd',
                duuid: 'disphone'
              )
            expect(resp[:token]).to eq identity.auth_token
          end
        end
      end
    end

    context 'invalid password' do
      before { mock_failed_response }

      it 'should not return an auth token' do
        resp =
          subject.resolve(
            email: user.email,
            password: 'bogus',
            duuid: 'disphone'
          )
        expect(resp[:token]).to eq nil
        expect(resp[:requires_2fa]).to eq false
        expect(resp[:errors]).to eq [
             {
               path: %w[attributes password],
               message:
                 'Incorrect email or password. You have 4 more attempts before your account will be put on a 30 minute sign-in hold.'
             }
           ]
      end

      it 'should set first_recent_failed_login_at and failed_login_count' do
        Timecop.freeze(Time.now.beginning_of_minute) do
          subject.resolve(email: user.email, password: 'bogus')
          user.reload
          expect(user.first_recent_failed_login_at).to eq Time.now
          expect(user.failed_login_count).to eq 1
        end
      end

      context 'user exceeds login attempt limit' do
        before do
          user.update(
            first_recent_failed_login_at: 1.minute.ago,
            failed_login_count: User::LOGIN_RETRY_LIMIT - 1
          )
        end

        it 'should not return an auth token' do
          resp =
            subject.resolve(
              email: user.email,
              password: 'bogus',
              duuid: 'disphone'
            )
          expect(resp[:token]).to eq nil
          expect(resp[:errors]).to eq [
               {
                 path: %w[attributes login],
                 message: 'Has been temporarily disabled'
               }
             ]
          expect(resp[:login_unlocks_at]).to_not eq nil
        end

        it 'should lock the user out of login' do
          Timecop.freeze(Time.now.beginning_of_minute) do
            subject.resolve(
              email: user.email,
              password: 'bogus',
              duuid: 'disphone'
            )
            user.reload
            expect(user.login_locked_at).to eq Time.now
            expect(user.login_unlocks_at).to eq Time.now + 30.minutes
            expect(user.failed_login_count).to eq 5
          end
        end
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation login($input: LoginInput!) {
        login(input: $input) {
          token
          pendingInvitationToken
          requires2fa
          loginUnlocksAt
          user {
            id
            email
            accounts {
              id
            }
          }
          errors {
            message
            path
          }
        }
      }
      GRAPHQL

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            email: user.email,
            password: 'P@ssw0rd',
            duuid: 'disphone',
            app_version: '1.0.0'
          }
        },
        context: {}
      )
    end

    it 'should return the expected response' do
      mock_good_response
      result = response.data['login']
      expect(result).to eq(
        {
          'errors' => [],
          'loginUnlocksAt' => nil,
          'pendingInvitationToken' => nil,
          'requires2fa' => false,
          'token' => identity.auth_token,
          'user' => {
            'accounts' => [],
            'id' => user.id.to_s,
            'email' => user.email
          }
        }
      )
    end

    context '2FA required' do
      let(:pa) { create(:person_application, user: user) }
      let!(:aa) do
        create(:account_application).tap do |a|
          a.update(person_applications: [pa])
        end
      end
      let(:response) do
        mutation(
          mutation_string,
          variables: {
            input: {
              email: user.email,
              password: 'P@ssw0rd',
              app_version: '2.7.2',
              duuid: 'a-new-device-appears'
            }
          },
          context: {}
        )
      end
      it 'should return the expected response' do
        mock_good_response
        result = response.data['login']
        expect(result).to eq(
          {
            'errors' => [],
            'loginUnlocksAt' => nil,
            'pendingInvitationToken' => nil,
            'requires2fa' => true,
            'token' => nil,
            'user' => {
              'accounts' => [],
              'id' => user.id.to_s,
              'email' => user.email.to_s
            }
          }
        )
      end
    end
  end
end
