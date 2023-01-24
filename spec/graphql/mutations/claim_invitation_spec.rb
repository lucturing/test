require 'rails_helper'

describe Mutations::ClaimInvitation do
  let(:tmp_user) { build(:user) }
  let(:user) do
    create(
      :user,
      pending_partner_first_name: tmp_user.first_name,
      pending_partner_last_name: tmp_user.last_name,
      pending_relationship_status: 'married'
    )
  end
  let(:invitation) do
    create(
      :invitation,
      sender: user,
      email: tmp_user.email,
      phone_number: tmp_user.phone_number,
      claimed_at: nil
    )
  end

  let(:ctx) { {} }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:resolve) do
    subject.resolve(
      claim_token: invitation.claim_token,
      verification_code: invitation.verification_code
    )
  end

  describe '#resolve' do
    it 'returns an error response if no invitation exists for the claim token' do
      expect(
        subject.resolve(
          claim_token: '1234',
          verification_code: invitation.verification_code
        )
      ).to eq OpenStruct.new(
           user: nil,
           auth_token: nil,
           errors: [
             { path: %w[attributes claimToken], message: 'does not exist' }
           ],
           temp_pass: nil
         )
    end

    it 'returns an error response if the verification code doesnt match the invitation' do
      expect(
        subject.resolve(
          claim_token: invitation.claim_token,
          verification_code: '1234'
        )
      ).to eq OpenStruct.new(
           user: nil,
           auth_token: nil,
           errors: [
             { path: %w[attributes verificationCode], message: 'is invalid' }
           ],
           temp_pass: nil
         )
    end

    it 'returns an error response if the invitation is for an email that is already an account and has a partner' do
      pfm = create(:pfm_user, email: invitation.email)
      user = create(:user, pfm_user: pfm)
      partner = create(:user)
      Relationship.create_couple(user: user, partner: partner)

      expect(
        subject.resolve(
          claim_token: invitation.claim_token,
          verification_code: invitation.verification_code
        )
      ).to eq OpenStruct.new(
           user: nil,
           auth_token: nil,
           errors: [
             {
               path: %w[attributes claimToken],
               message: "#{invitation.email} already has a partner"
             }
           ],
           temp_pass: nil
         )
    end

    it 'returns an error if for some reason the sender is nil' do
      invitation.sender.destroy
      expect(resolve).to eq OpenStruct.new(
           user: nil,
           auth_token: nil,
           errors: [
             {
               path: %w[attributes claimToken],
               message: 'is invalid, sender doesnt exist'
             }
           ],
           temp_pass: nil
         )
    end

    it 'returns an error if the invitation is already claimed' do
      invitation.update(claimed_at: Time.now.utc)
      expect(resolve).to eq OpenStruct.new(
           user: nil,
           auth_token: nil,
           errors: [
             { path: %w[attributes claimToken], message: 'is already claimed' }
           ],
           temp_pass: nil
         )
    end

    context 'user is already signed in and claiming' do
      let(:claimant) { create(:user) }
      let(:ctx) { { current_user: claimant } }
      let(:invitation) do
        create(
          :invitation,
          sender: user,
          email: claimant.email,
          phone_number: claimant.phone_number,
          claimed_at: nil
        )
      end

      it 'claims the invitation for the signed in user' do
        claimed_user = resolve[:user]
        expect(claimed_user.onboarding_partner.id).to eq user.id
        expect(claimed_user.id).to eq claimant.id
        expect(claimed_user.first_name).to eq claimant.first_name
        expect(claimed_user.last_name).to eq claimant.last_name
        expect(claimed_user.email).to eq claimant.email
        expect(claimed_user.phone_number).to eq claimant.phone_number
      end

      it 'creates an analytics event for the user' do
        user = resolve[:user]
        expect(user.analytics_events.count).to eq 1
        evt = user.analytics_events.last
        expect(evt.user).to eq user
        expect(evt.name).to eq 'sign-up'
        expect(evt.data).to eq(
          { 'pfm_user' => true, 'user_type' => 'partner', 'path' => 'invite' }
        )
        expect(evt.source).to eq 'ruby'
        expect(evt.target).to eq 'mixpanel'
      end
    end

    context 'pfm_user doesnt exist for claimant' do
      it 'it creates a user and a pfm user with expected attributes' do
        user = resolve[:user]
        expect(user.persisted?).to eq true
        expect(user.first_name).to eq tmp_user.first_name
        expect(user.last_name).to eq tmp_user.last_name
        expect(user.email).to eq invitation.email
        expect(user.phone_number).to eq invitation.phone_number
        expect(user.pfm_user).to be_present
      end

      it 'associates the new user with the inviter' do
        expect(user.onboarding_partner).to eq nil
        resolve
        expect(user.reload.onboarding_partner).to_not eq nil
        expect(user.relationships.last.status).to eq 'married'
      end

      it 'sets the invitation as claimed' do
        expect(invitation.claimed?).to eq false
        resolve
        expect(invitation.reload.claimed?).to eq true
      end

      it 'clears the pending partner info from the user' do
        expect(user.pending_partner_first_name).to_not eq nil
        expect(user.pending_partner_last_name).to_not eq nil
        expect(user.pending_relationship_status).to_not eq nil
        resolve
        user.reload
        expect(user.pending_partner_first_name).to eq nil
        expect(user.pending_partner_last_name).to eq nil
        expect(user.pending_relationship_status).to eq nil
      end

      it 'returns the expected response' do
        response = resolve
        expect(response[:user]).to eq user.reload.onboarding_partner
        expect(response[:errors]).to eq []
        expect(response[:auth_token]).to_not eq nil
      end

      it 'creates an analytics event for the user' do
        user = resolve[:user]
        expect(user.analytics_events.count).to eq 1
        evt = user.analytics_events.last
        expect(evt.user).to eq user
        expect(evt.name).to eq 'sign-up'
        expect(evt.data).to eq(
          { 'pfm_user' => false, 'user_type' => 'partner', 'path' => 'invite' }
        )
        expect(evt.source).to eq 'ruby'
        expect(evt.target).to eq 'mixpanel'
      end

      context 'device UUID is provided' do
        let(:resolve) do
          subject.resolve(
            claim_token: invitation.claim_token,
            verification_code: invitation.verification_code,
            duuid: 'new_duuid'
          )
        end
        it 'stores the users device UUID' do
          expect { resolve }.to(
            change do
              user.reload.onboarding_partner&.device_registrations&.last
            end.to(an_object_having_attributes(duuid: 'new_duuid'))
          )
        end
      end
    end

    context 'pfm_user already exists for claimant' do
      let!(:pfm_user) do
        create(
          :pfm_user,
          email: invitation.email,
          phone_number: invitation.phone_number
        )
      end

      it 'it creates a user for existing pfm user with expected attributes' do
        user = resolve[:user]
        expect(user.persisted?).to eq true
        expect(user.first_name).to eq tmp_user.first_name
        expect(user.last_name).to eq tmp_user.last_name
        expect(user.email).to eq invitation.email
        expect(user.phone_number).to eq invitation.phone_number
        expect(user.pfm_user).to eq pfm_user
      end

      it 'associates the new user with the inviter' do
        expect(user.onboarding_partner).to eq nil
        resolve
        expect(user.reload.onboarding_partner).to_not eq nil
        expect(user.relationships.last.status).to eq 'married'
      end

      it 'sets the invitation as claimed' do
        expect(invitation.claimed?).to eq false
        resolve
        expect(invitation.reload.claimed?).to eq true
      end

      it 'clears the pending partner info from the user' do
        expect(user.pending_partner_first_name).to_not eq nil
        expect(user.pending_partner_last_name).to_not eq nil
        expect(user.pending_relationship_status).to_not eq nil
        resolve
        user.reload
        expect(user.pending_partner_first_name).to eq nil
        expect(user.pending_partner_last_name).to eq nil
        expect(user.pending_relationship_status).to eq nil
      end

      it 'returns the expected response' do
        response = resolve
        expect(response[:user]).to eq user.reload.onboarding_partner
        expect(response[:errors]).to eq []
        expect(response[:auth_token]).to_not eq nil
        expect(response[:temp_pass]).to eq nil
      end

      context 'device UUID is provided' do
        let(:args) do
          {
            claim_token: invitation.claim_token,
            verification_code: invitation.verification_code,
            duuid: 'new_duuid'
          }
        end
        let(:resolve) { subject.resolve(**args) }

        let(:params) do
          { platform: 'android', device_name: "dave's galaxy s9000" }
        end

        it 'stores the users device UUID' do
          expect { resolve }.to(
            change { user.reload.onboarding_partner&.device_registrations&.last }.to(
              an_object_having_attributes(duuid: 'new_duuid')
            )
          )
        end

        it 'stores the device_name and platform' do
          subject.resolve(**args.merge(params))
          expect(
            user.onboarding_partner.reload&.device_registrations.last
          ).to have_attributes(
            platform: params[:os_platform],
            device_name: params[:device_name]
          )
        end
      end
    end
  end
end
