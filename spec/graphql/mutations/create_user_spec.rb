require 'rails_helper'

describe Mutations::CreateUser do
  let(:ctx) { {} }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:identity_id) { SecureRandom.uuid }
  let(:identity) do
    OpenStruct.new(
      id: identity_id,
      first_name: user.first_name,
      last_name: user.last_name,
      email: user.email,
      phone_number: user.phone_number,
      auth_token: SecureRandom.hex,
      error: []
    )
  end
  let(:user) { build(:user) }

  let(:mock_found_user_response) do
    allow(Heimdall::User).to receive(:find_by_email).and_return(
      OpenStruct.new(data: identity)
    )
  end
  let(:mock_not_found_user_response) do
    allow(Heimdall::User).to receive(:find_by_email).and_return(
      OpenStruct.new(data: OpenStruct.new)
    )
  end

  let(:mock_good_response) do
    allow(Heimdall::User).to receive(:create).and_return(
      OpenStruct.new(data: identity)
    )
  end

  let(:mock_bad_response) do
    allow(Heimdall::User).to receive(:create).and_return(
      OpenStruct.new(data: OpenStruct.new(error: ['invalid email or password']))
    )
  end

  before do
    allow(Heimdall::User).to receive(:get_auth_token_for_id).and_return(
      SecureRandom.hex
    )
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      describe 'invalid arguments' do
        it 'raises an error if the email or password are empty' do
          r = subject.resolve(email: '', password: '')
          expect(r.user).to eq nil
          expect(r.errors).to match_array(
            [{ path: %w[attributes email], message: 'cannot be blank' }]
          )
          r = subject.resolve(email: user.email, password: '')
          expect(r.user).to eq nil
          expect(r.errors).to match_array(
            [{ path: %w[attributes password], message: 'cannot be blank' }]
          )
        end

        it 'raises an error if the email is already taken' do
          allow(Heimdall::User).to receive(:create)

          user.save!
          mock_found_user_response
          r = subject.resolve(email: user.email, password: 'P@ssw0rd')
          expect(r.user).to eq nil
          expect(r.errors).to eq [
               {
                 path: %w[attributes email],
                 message:
                   'A user with that email already exists. Please login instead.'
               }
             ]
        end

        it 'raises an error if the email doesnt pass validation' do
          r = subject.resolve(email: 'not an email', password: 'P@ssw0rd')
          expect(r.user).to eq nil
          expect(r.errors).to eq [
               {
                 path: %w[attributes email],
                 message: 'must be a valid email address'
               }
             ]
        end

        it 'raises an error if the password doesnt pass validation' do
          r = subject.resolve(email: build(:user).email, password: 'pass')
          expect(r.user).to eq nil
          expect(r.errors).to eq [
               {
                 path: %w[attributes password],
                 message:
                   'must have at least 1 number, must be more than 8 characters, and must have at least 1 capital letter'
               }
             ]
        end
      end

      describe 'with valid arguments' do
        let(:email) { identity.email }
        let(:password) { 'P@ssw0rd' }

        before do
          mock_not_found_user_response
          mock_good_response
        end

        it 'creates an authentication user and a local user object' do
          expect_any_instance_of(User).to receive(
            :auth_token
          ).and_return identity.auth_token
          mock_not_found_user_response
          expect(Heimdall::User).to receive(:create)
            .with(data: { email: identity.email, password: password })
            .and_return(OpenStruct.new(data: identity))
          r = subject.resolve(email: email, password: password)

          expect(r.user).to be_a User
          expect(r.user.email).to eq identity.email
          expect(r.user.persisted?).to eq true
          expect(r.auth_token).to eq identity.auth_token
        end

        it 'associates user with a referral log if token is provided' do
          referral_log = create :referral_log
          expect {
            subject.resolve(
              email: email,
              password: password,
              referrer_token: referral_log.token
            )
          }.to change { referral_log.reload.referred_user }
            .from(nil)
            .to(a_kind_of(User))
        end

        it 'does not associate user with a referral log w/bad token' do
          expect {
            subject.resolve(
              email: email,
              password: password,
              referrer_token: 'garbage'
            )
          }.to_not change { ReferralLog.all.to_a }
        end

        it 'creates an analytics event for the user' do
          user = subject.resolve(email: email, password: password).user
          expect(user.analytics_events.count).to eq 1
          evt = user.analytics_events.last
          expect(evt.user).to eq user
          expect(evt.name).to eq 'sign-up'
          expect(evt.data).to eq(
            { 'user_type' => 'primary', 'path' => 'primary' }
          )
          expect(evt.source).to eq 'ruby'
          expect(evt.target).to eq 'mixpanel'
        end

        context 'device UUID is provided' do
          let(:args) do
            { email: email, password: password, duuid: 'spaghetti' }
          end
          before do
            mock_not_found_user_response
            mock_good_response
          end

          it 'stores the users device UUID if provided' do
            expect do
              subject.resolve(
                email: email,
                password: password,
                duuid: 'new_duuid'
              )
            end.to change(DeviceRegistration, :count).by(1)
          end

          it 'stores the device_name and platform' do
            subject.resolve(
              **args.merge(
                { os_platform: 'android', device_name: "dave's galaxy s9000" }
              )
            )
            expect(
              User.find_by(email: email).reload&.device_registrations.last
            ).to have_attributes(
              platform: 'android',
              device_name: "dave's galaxy s9000"
            )
          end

          context 'when user already exists' do
            before { allow(Heimdall::User).to receive(:create) { identity } }

            let!(:existing_user) do
              create :user, email: email, identity_id: identity_id
            end

            it 'does not create a new user' do
              expect {
                subject.resolve(
                  email: email,
                  password: password,
                  duuid: 'new_duuid'
                )
              }.to_not change(User, :count)
            end

            it 'returns an error' do
              r =
                subject.resolve(
                  email: email,
                  password: password,
                  duuid: 'new_duuid'
                )
              expect(r.errors).to eq [
                   {
                     message:
                       'A user with that email already exists. Please login instead.',
                     path: %w[attributes email]
                   }
                 ]
            end
          end
        end
      end
    end
  end
end
