require 'rails_helper'

describe Mutations::CreateUser do
  let(:ctx) { {} }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      describe 'invalid arguments' do
        it 'requires email and password and optional takes global id' do
          expect { subject.resolve }.to raise_error ArgumentError
          expect {
            subject.resolve(email: 'test@test.com')
          }.to raise_error ArgumentError
          expect {
            subject.resolve(email: 'test@test.com', password: 'P@ssw0rd')
          }.to_not raise_error
          expect do
            subject.resolve(
              email: 'test@test.com',
              password: 'P@ssw0rd',
              global_id: '12345'
            )
          end.to_not raise_error
        end

        it 'raises an error if the email or password are empty' do
          r = subject.resolve(email: '', password: '')
          expect(r.user).to eq nil
          expect(r.errors).to match_array(
            [
              { path: %w[attributes email], message: 'cannot be blank' },
              { path: %w[attributes password], message: 'cannot be blank' }
            ]
          )
        end

        it 'raises an error if the email is already taken' do
          user = create(:user)
          r = subject.resolve(email: user.email, password: 'P@ssw0rd')
          expect(r.user).to eq nil
          expect(r.errors).to eq [
               { path: %w[attributes email], message: 'is already taken' }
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
                 message: 'is too short (minimum is 6 characters)'
               }
             ]
        end
      end

      describe 'with valid arguments' do
        let(:email) { build(:user).email }
        let(:password) { 'P@ssw0rd' }

        it 'returns an error if waitlist is on' do
          expect(ENV).to receive(:fetch).with(
            'GLOBAL_WAITLIST_ON',
            false
          ).and_return 'true'
          expect(
            subject.resolve(email: email, password: password)
          ).to eq OpenStruct.new(
               user: nil,
               errors: [
                 {
                   path: %w[attributes email],
                   message: 'Sorry, Zeta Joint Cards is currently invite only'
                 }
               ],
               auth_token: nil
             )
        end

        it 'creates an authentication user and a local user object' do
          expect(PfmUser.find_by(email: email)).to eq nil
          r = subject.resolve(email: email, password: password)
          expect(r.user).to be_a User
          expect(r.user.pfm_user).to be_a PfmUser
          expect(r.user.persisted?).to eq true
          expect(r.user.pfm_user.persisted?).to eq true
          expect(
            PfmUser.find_by(email: email).valid_password?(password)
          ).to eq true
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
            {
              'pfm_user' => false,
              'user_type' => 'primary',
              'path' => 'primary'
            }
          )
          expect(evt.source).to eq 'ruby'
          expect(evt.target).to eq 'mixpanel'
        end

        describe 'with an existing identity' do
          let(:identity) { PfmIdentity.create.reload }

          it 'updates an existing unclaimed identity to the new user' do
            expect(identity.source).to eq nil
            subject.resolve(
              email: email,
              password: password,
              global_id: identity.global_id
            )
            user = PfmUser.find_by(email: email)
            expect(identity.reload.source).to eq user
          end
        end

        context 'device UUID is provided' do
          let(:args) do
            { email: email, password: password, duuid: 'spaghetti' }
          end
          it 'stores the users device UUID if provided' do
            expect do
              subject.resolve(
                email: email,
                password: password,
                duuid: 'new_duuid'
              )
            end.to(
              change do
                PfmUser.find_by(email: email)&.user&.device_registrations&.last
              end.to(an_object_having_attributes(duuid: 'new_duuid'))
            )
          end

          it 'stores the device_name and platform' do
            subject.resolve(
              **args.merge(
                { os_platform: 'android', device_name: "dave's galaxy s9000" }
              )
            )
            expect(
              PfmUser
                .find_by(email: email)
                .user
                .reload
                &.device_registrations
                .last
            ).to have_attributes(
              platform: 'android',
              device_name: "dave's galaxy s9000"
            )
          end
        end
      end
    end
  end
end
