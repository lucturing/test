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

  let(:identity) do
    OpenStruct.new(
      id: SecureRandom.uuid,
      first_name: user.first_name,
      last_name: user.last_name,
      email: user.email,
      phone_number: user.phone_number,
      auth_token: SecureRandom.hex,
      error: []
    )
  end

  let(:mock_found_user_response) do
    allow(Heimdall::User).to receive(:find_by_email).and_return(
      OpenStruct.new(data: identity)
    )
  end
  let(:mock_found_user_by_id_response) do
    allow(Heimdall::User).to receive(:find_by_id).and_return(
      OpenStruct.new(data: identity)
    )
  end
  let(:mock_not_found_user_response) do
    allow(Heimdall::User).to receive(:find_by_email).and_return(
      OpenStruct.new(data: OpenStruct.new)
    )
  end

  let(:mock_good_create_response) do
    allow(Heimdall::User).to receive(:create).and_return(
      OpenStruct.new(data: identity)
    )
  end

  let(:mock_bad_create_response) do
    allow(Heimdall::User).to receive(:create).and_return(
      OpenStruct.new(data: OpenStruct.new(error: 'this is bad yo'))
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

  before do
    allow(Heimdall::User).to receive(:find_by_id).and_return(
      OpenStruct.new(
        data:
          OpenStruct.new(id: SecureRandom.uuid, auth_token: SecureRandom.hex)
      )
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
           temp_pass: nil,
           invitation: nil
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
           temp_pass: nil,
           invitation: nil
         )
    end

    it 'returns an error response if the invitation is for an email that is already an account and has a partner' do
      user = create(:user, email: invitation.email)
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
           temp_pass: nil,
           invitation: nil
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
           temp_pass: nil,
           invitation: nil
         )
    end

    it 'returns an error if the invitation is already claimed' do
      invitation.update(claimed_at: Time.current)
      expect(resolve).to eq OpenStruct.new(
           user: nil,
           auth_token: nil,
           errors: [
             { path: %w[attributes claimToken], message: 'is already claimed' }
           ],
           temp_pass: nil,
           invitation: nil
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
        mock_found_user_by_id_response
        claimed_user = resolve[:user]
        expect(claimed_user.onboarding_partner.id).to eq user.id
        expect(claimed_user.id).to eq claimant.id
        expect(claimed_user.first_name).to eq claimant.first_name
        expect(claimed_user.last_name).to eq claimant.last_name
        expect(claimed_user.email).to eq claimant.email
        expect(claimed_user.phone_number).to eq claimant.phone_number
      end
    end

    context 'identity doesnt exist for claimant' do
      before { mock_not_found_user_response }

      context 'for a clean heimdall creation' do
        before { mock_good_create_response }

        it 'it creates a user and identity with expected attributes' do
          user = resolve[:user]
          expect(user.persisted?).to eq true
          expect(user.first_name).to eq tmp_user.first_name
          expect(user.last_name).to eq tmp_user.last_name
          expect(user.email).to eq invitation.email
          expect(user.phone_number).to eq invitation.phone_number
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
    end

    context 'user is signed in and claiming' do
      before { mock_found_user_response }
      let(:user2) do
        create(
          :user,
          email: invitation.email,
          phone_number: invitation.phone_number
        )
      end

      let(:resolve) do
        described_class
          .new(object: nil, context: { current_user: user2 }, field: nil)
          .resolve(
            claim_token: invitation.claim_token,
            verification_code: invitation.verification_code
          )
      end

      it 'it updates the existing user with expected attributes' do
        mock_found_user_by_id_response
        user = resolve[:user]
        expect(user.persisted?).to eq true
        expect(user.first_name).to eq tmp_user.first_name
        expect(user.last_name).to eq tmp_user.last_name
        expect(user.email).to eq invitation.email
        expect(user.phone_number).to eq invitation.phone_number
      end

      it 'associates the new user with the inviter' do
        mock_found_user_by_id_response
        expect(user2.onboarding_partner).to eq nil
        resolve
        expect(user2.reload.onboarding_partner).to eq user
        expect(user2.relationships.last.status).to eq 'married'
      end

      it 'sets the invitation as claimed' do
        mock_found_user_by_id_response
        expect(invitation.claimed?).to eq false
        resolve
        expect(invitation.reload.claimed?).to eq true
      end

      it 'clears the pending partner info from the user' do
        mock_found_user_by_id_response
        expect(user.pending_partner_first_name).to_not eq nil
        expect(user.pending_partner_last_name).to_not eq nil
        expect(user.pending_relationship_status).to_not eq nil
        resolve
        user.reload
        expect(user.pending_partner_first_name).to eq nil
        expect(user.pending_partner_last_name).to eq nil
        expect(user.pending_relationship_status).to eq nil
        expect(user2.first_name).to eq tmp_user.first_name
        expect(user2.last_name).to eq tmp_user.last_name
      end

      it 'returns the expected response' do
        mock_found_user_by_id_response
        response = resolve
        expect(response[:user]).to eq user2.reload
        expect(response[:errors]).to eq []
        expect(response[:auth_token]).to_not eq nil
        expect(response[:temp_pass]).to eq nil
      end
    end
  end
end
