require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Login do
  context 'with a pfm user and a wasabi user' do
    let(:pfm_user) { create(:pfm_user, password: 'P@ssw0rd') }
    let!(:user) { create(:user, pfm_user: pfm_user) }
    let(:ctx) { {} }
    let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

    context 'valid password' do
      it 'should return an auth token with the encoded pfm user id' do
        resp = subject.resolve(email: user.email, password: 'P@ssw0rd')
        expect(resp[:token]).to_not eq nil
        verify = AuthToken.verify(resp[:token])
        expect(verify.payload[:pfm_user_id]).to eq pfm_user.id
      end

      context 'referral token is present in cookies' do
        let(:log) { create :referral_log }
        let(:ctx) { { cookies: { 'ZJCReferrerToken' => log.token } } }

        it 'associates the user with the referral link' do
          expect {
            subject.resolve(email: user.email, password: 'P@ssw0rd')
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
              referrer_token: log.token
            )
          }.to change { log.reload.referred_user }.from(nil).to(user)
        end
      end

      context 'when device is not recognized as belonging to this user' do
        context '2fa feature flag enabled' do
          before do
            allow_any_instance_of(described_class).to receive(
              :app_version_supports_2fa?
            ).and_return true

            allow_any_instance_of(described_class).to receive(
              :feature_flag_2fa_enabled?
            ).and_return true
          end

          it 'requires 2fa login before proceeding' do
            resp =
              subject.resolve(
                email: user.email,
                password: 'P@ssw0rd',
                duuid: 'new_duuid'
              )
            expect(resp[:user].id).to eq(user.id)
            expect(resp[:token]).to eq nil
            expect(resp[:errors]).to eq []
            expect(resp[:requires_2fa]).to be true
          end
        end

        context '2fa feature flag disabled' do
          before do
            allow_any_instance_of(described_class).to receive(
              :app_version_supports_2fa?
            ).and_return true

            allow_any_instance_of(described_class).to receive(
              :feature_flag_2fa_enabled?
            ).and_return false
          end

          it 'allows sign-in' do
            resp =
              subject.resolve(
                email: user.email,
                password: 'P@ssw0rd',
                duuid: 'new_duuid'
              )
            expect(resp[:token]).to_not eq nil
            verify = AuthToken.verify(resp[:token])
            expect(verify.payload[:pfm_user_id]).to eq pfm_user.id
          end

          it 'stores the users device UUID' do
            expect {
              subject.resolve(
                email: user.email,
                password: 'P@ssw0rd',
                duuid: 'new_duuid',
                os_platform: 'android',
                device_name: 'rennylou reynolds'
              )
            }.to change {
              user.device_registrations.last&.values_at(
                :duuid,
                :platform,
                :device_name
              )
            }.to(['new_duuid', 'android', 'rennylou reynolds'])
          end
        end

        context 'user app version does not support 2fa' do
          before do
            allow_any_instance_of(described_class).to receive(
              :app_version_supports_2fa?
            ).and_return false

            allow_any_instance_of(described_class).to receive(
              :feature_flag_2fa_enabled?
            ).and_return true
          end
          it 'allows sign-in' do
            resp =
              subject.resolve(
                email: user.email,
                password: 'P@ssw0rd',
                duuid: 'new_duuid'
              )
            expect(resp[:token]).to_not eq nil
            verify = AuthToken.verify(resp[:token])
            expect(verify.payload[:pfm_user_id]).to eq pfm_user.id
          end
        end
      end

      context 'when failed login info exists' do
        let(:nowish) { Time.current.beginning_of_minute }
        context 'login_locked_at is < 30 minutes ago' do
          let!(:user) do
            create(
              :user,
              pfm_user: pfm_user,
              failed_login_count: 5,
              login_locked_at: nowish - 20.minutes,
              first_recent_failed_login_at: nowish - 40.minutes
            )
          end

          it 'should not return an auth token' do
            allow_any_instance_of(described_class).to receive(
              :app_version_supports_2fa?
            ).and_return true

            allow_any_instance_of(described_class).to receive(
              :feature_flag_2fa_enabled?
            ).and_return true

            resp = subject.resolve(email: pfm_user.email, password: 'P@ssw0rd')
            expect(resp.token).to eq nil
            expect(resp.login_unlocks_at).to eq nowish + 10.minutes
            expect(resp.login_locked).to eq true
            expect(resp.requires_2fa).to eq false
            expect(resp.remaining_login_attempts).to eq 0
            expect(resp.errors).to eq [
                 {
                   path: %w[attributes login],
                   message: 'Has been temporarily disabled'
                 }
               ]
          end

          context 'feature flag is disabled' do
            it 'should return an auth token with the encoded pfm user id' do
              allow_any_instance_of(described_class).to receive(
                :app_version_supports_2fa?
              ).and_return true

              allow_any_instance_of(described_class).to receive(
                :feature_flag_2fa_enabled?
              ).and_return false

              resp = subject.resolve(email: user.email, password: 'P@ssw0rd')
              expect(resp[:token]).to_not eq nil
              verify = AuthToken.verify(resp[:token])
              expect(verify.payload[:pfm_user_id]).to eq pfm_user.id
            end
          end

          context 'user app version does not support 2FA' do
            let(:user_app_version) { '2.7.0' }

            it 'should return an auth token with the encoded pfm user id' do
              resp = subject.resolve(email: user.email, password: 'P@ssw0rd')
              expect(resp[:token]).to_not eq nil
              verify = AuthToken.verify(resp[:token])
              expect(verify.payload[:pfm_user_id]).to eq pfm_user.id
            end
          end
        end

        context 'login_locked_at is > 30 minutes ago' do
          let!(:user) do
            create(
              :user,
              pfm_user: pfm_user,
              failed_login_count: 5,
              login_locked_at: Time.current - 31.minutes,
              first_recent_failed_login_at: Time.current - 40.minutes
            )
          end

          it 'should clear any failed login attributes from User model' do
            expect do
              subject.resolve(email: pfm_user.email, password: 'P@ssw0rd')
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
            resp = subject.resolve(email: pfm_user.email, password: 'P@ssw0rd')
            expect(resp[:token]).to_not eq nil
            verify = AuthToken.verify(resp[:token])
            expect(verify.payload[:pfm_user_id]).to eq pfm_user.id
          end
        end
      end
    end

    context 'invalid password' do
      it 'should not return an auth token' do
        resp = subject.resolve(email: user.email, password: 'bogus')
        expect(resp[:token]).to eq nil
        expect(resp[:remaining_login_attempts]).to eq(
          User::LOGIN_RETRY_LIMIT - 1
        )
        expect(resp[:login_locked]).to eq false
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
        let(:user) do
          create :user,
                 first_recent_failed_login_at: 1.minute.ago,
                 failed_login_count: User::LOGIN_RETRY_LIMIT - 1
        end

        it 'should not return an auth token' do
          resp = subject.resolve(email: user.email, password: 'bogus')
          expect(resp[:token]).to eq nil
          expect(resp[:errors]).to eq [
               {
                 path: %w[attributes login],
                 message: 'Has been temporarily disabled'
               }
             ]
          expect(resp[:remaining_login_attempts]).to eq(0)
        end

        it 'should lock the user out of login' do
          Timecop.freeze(Time.now.beginning_of_minute) do
            subject.resolve(email: user.email, password: 'bogus')
            user.reload
            expect(user.login_locked_at).to eq Time.now
            expect(user.login_unlocks_at).to eq Time.now + 30.minutes
            expect(user.failed_login_count).to eq 5
          end
        end
      end
    end
  end

  context 'with a pfm user but no local user' do
    let(:pfm_user) { create(:pfm_user, password: 'P@ssw0rd') }
    let(:ctx) { {} }
    let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

    context 'and an invalid password' do
      it 'should not return an auth token' do
        resp = subject.resolve(email: pfm_user.email, password: 'bogus')
        expect(resp[:token]).to eq nil
        expect(resp[:login_locked]).to eq false
        expect(resp[:requires_2fa]).to eq false
        expect(resp[:remaining_login_attempts]).to eq nil
      end
    end

    context 'with a valid password' do
      it 'should return an auth token with the and a new user' do
        resp = subject.resolve(email: pfm_user.email, password: 'P@ssw0rd')
        expect(resp[:token]).to_not eq nil
        verify = AuthToken.verify(resp[:token])
        expect(verify.payload[:pfm_user_id]).to eq pfm_user.id
        expect(resp[:user]).to_not eq nil
        expect(resp[:errors]).to eq([])
        expect(resp[:new_user]).to eq true
        expect(resp[:needs_beta_listed]).to eq false
      end

      it 'returns betalisted if enabled' do
        expect(subject).to receive(:waitlist_enabled).and_return true
        resp = subject.resolve(email: pfm_user.email, password: 'P@ssw0rd')
        expect(resp[:token]).to eq nil
        expect(resp[:user]).to eq nil
        expect(resp[:errors]).to eq([])
        expect(resp[:new_user]).to eq false
        expect(resp[:needs_beta_listed]).to eq true
      end
    end
  end

  describe 'integration' do
    let(:pfm_user) { create(:pfm_user, password: 'P@ssw0rd') }
    let!(:user) { create(:user, pfm_user: pfm_user) }

    let(:mutation_string) { <<-GRAPHQL }
      mutation login($input: LoginInput!) {
        login(input: $input) {
          token
          newUser
          pendingInvitationToken
          requires2fa
          remainingLoginAttempts
          loginUnlocksAt
          loginLocked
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
            password: 'P@ssw0rd'
          }
        },
        context: {}
      )
    end

    it 'should return the expected response' do
      result = response.data['login']
      expect(result).to eq(
        {
          'errors' => [],
          'loginLocked' => false,
          'loginUnlocksAt' => nil,
          'newUser' => false,
          'pendingInvitationToken' => nil,
          'remainingLoginAttempts' => nil,
          'requires2fa' => false,
          'token' => pfm_user.auth_token,
          'user' => {
            'accounts' => [],
            'id' => user.id.to_s,
            'email' => user.email
          }
        }
      )
    end

    context '2FA required' do
      let!(:initial_2fa_flag) { ENV['2FA_FEATURE_ENABLED'] }
      let!(:initial_2fa_version) { ENV['2FA_MINIMUM_APP_VERSION'] }

      before do
        ENV['2FA_FEATURE_ENABLED'] = 'true'
        ENV['2FA_MINIMUM_APP_VERSION'] = '2.7.2'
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
        result = response.data['login']
        expect(result).to eq(
          {
            'errors' => [],
            'loginLocked' => false,
            'loginUnlocksAt' => nil,
            'newUser' => false,
            'pendingInvitationToken' => nil,
            'remainingLoginAttempts' => nil,
            'requires2fa' => true,
            'token' => nil,
            'user' => {
              'accounts' => [],
              'id' => user.id.to_s,
              'email' => nil
            }
          }
        )
      end
    end
  end
end
