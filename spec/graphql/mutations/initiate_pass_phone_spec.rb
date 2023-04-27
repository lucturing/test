require 'rails_helper'

describe Mutations::InitiatePassPhone do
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

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:resolve) { subject.resolve(claim_token: invitation.claim_token) }

  describe '#resolve' do
    it 'returns an error response if the user isnt signed in' do
      expect(
        described_class
          .new(object: nil, context: {}, field: nil)
          .resolve(claim_token: invitation.claim_token)
      ).to eq OpenStruct.new(
           errors: [
             { path: %w[attributes user], message: 'must be signed in' }
           ],
           temp_pass: nil,
           existing_pfm: false,
           partner: nil
         )
    end

    it 'returns an error response if the user has a partner' do
      expect(user).to receive(:onboarding_partner).and_return(tmp_user)
      expect(resolve).to eq OpenStruct.new(
           errors: [
             { path: %w[attributes user], message: 'already has a partner' }
           ],
           temp_pass: nil,
           existing_pfm: false,
           partner: nil
         )
    end

    it 'returns an error response if an invitation cant be found with the claim token' do
      expect(subject.resolve(claim_token: '1234')).to eq OpenStruct.new(
           errors: [{ path: %w[attributes claimToken], message: 'is invalid' }],
           temp_pass: nil,
           existing_pfm: false,
           partner: nil
         )
    end

    it 'returns an error response if an invitation exists for the claim token but its not the current users' do
      invitation.update(sender: create(:user))
      expect(resolve).to eq OpenStruct.new(
           errors: [{ path: %w[attributes claimToken], message: 'is invalid' }],
           temp_pass: nil,
           existing_pfm: false,
           partner: nil
         )
    end

    it 'returns an error response if the invitation is already claimed' do
      invitation.claim!
      expect(resolve).to eq OpenStruct.new(
           errors: [
             { path: %w[attributes claimToken], message: 'is already claimed' }
           ],
           temp_pass: nil,
           existing_pfm: false,
           partner: nil
         )
    end

    it 'returns an error response if there is an existing pfm user and local user' do
      tmp_user.save!
      expect(resolve).to eq OpenStruct.new(
           errors: [
             { path: %w[attributes email], message: 'is already taken' }
           ],
           temp_pass: nil,
           existing_pfm: false,
           partner: nil
         )
    end

    it 'creates and records all the necessary information for a clean pass the phone' do
      expect(Heimdall::User).to receive(:find_by_email).and_return(
        OpenStruct.new(data: OpenStruct.new)
      )
      temp_pass = SecureRandom.hex
      allow_any_instance_of(Invitations::PassDeviceInitiator).to receive(
        :temp_pass
      ).and_return(temp_pass)
      expect(Heimdall::User).to receive(:create)
        .with(
          data: {
            preferred_first_name: tmp_user.first_name,
            last_name: tmp_user.last_name,
            email: tmp_user.email,
            phone_number: tmp_user.phone_number,
            password: temp_pass
          }
        )
        .and_return(
          OpenStruct.new(
            data:
              OpenStruct.new(
                id: SecureRandom.uuid,
                preferred_first_name: tmp_user.first_name,
                last_name: tmp_user.last_name,
                email: tmp_user.email,
                phone_number: tmp_user.phone_number
              )
          )
        )
      resp = resolve
      expect(resolve.partner).to be_a User
      expect(resolve.partner.email).to eq tmp_user.email
      expect(resolve.errors).to eq []
      expect(resolve.temp_pass).to_not eq nil
      expect(resolve.existing_pfm).to_not eq nil
      expect(user.reload.onboarding_partner).to eq resolve.partner
      expect(user.invitations.first.claimed?).to eq true
    end
  end
end
