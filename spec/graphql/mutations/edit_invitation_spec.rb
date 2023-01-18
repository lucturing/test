require 'rails_helper'

describe Mutations::EditInvitation do
  let(:pending) { build(:user) }
  let(:sender) do
    create(
      :user,
      pending_partner_first_name: pending.first_name,
      pending_partner_last_name: pending.last_name,
      pending_relationship_status: 'married'
    )
  end
  let(:invitation) do
    Invitation.create(
      email: pending.email,
      phone_number: pending.phone_number.gsub(/\D+/, ''),
      sender: sender
    )
  end
  let(:context) { { current_user: sender } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:context) { {} }

      it 'returns the expected error response' do
        expect(subject.resolve(id: invitation.id)).to eq OpenStruct.new(
             invitation: nil,
             errors: [
               { path: %w[attributes user], message: 'Must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      it 'retuns an error if the invitation cant be found' do
        expect(subject.resolve(id: 1234)).to eq OpenStruct.new(
             invitation: nil,
             errors: [
               { path: %w[attributes id], message: 'Could not be found' }
             ]
           )
      end

      it 'sets the pending user information' do
        expect(sender.pending_partner_first_name).to_not eq 'Pending'
        expect(sender.pending_partner_last_name).to_not eq 'Partner'
        expect(sender.pending_relationship_status).to_not eq 'livingTogether'
        subject.resolve(
          id: invitation.id,
          email: pending.email,
          phone_number: pending.phone_number,
          pending_partner_first_name: 'Pending',
          pending_partner_last_name: 'Partner',
          pending_relationship_status: 'married'
        )
        sender.reload
        expect(sender.pending_partner_first_name).to eq 'Pending'
        expect(sender.pending_partner_last_name).to eq 'Partner'
        expect(sender.pending_relationship_status).to eq 'married'
      end

      it 'updates the email if its unused and valid' do
        expect(invitation.email).to_not eq 'test@user.com'
        subject.resolve(id: invitation.id, email: 'test@user.com')
        expect(invitation.reload.email).to eq 'test@user.com'
      end

      it 'returns an error if the email is already taken by an invitation' do
        Invitation.create!(
          sender: create(:user),
          email: 'other@user.com',
          phone_number: '111-111-1111'
        )
        expect(
          subject.resolve(id: invitation.id, email: 'other@user.com')
        ).to eq OpenStruct.new(
             invitation: nil,
             errors: [
               {
                 path: %w[attributes email],
                 message: 'Sorry, that email address is already in use.'
               }
             ]
           )
      end

      it 'returns an error if the email is already taken by a user' do
        user = create(:user)
        expect(
          subject.resolve(id: invitation.id, email: user.email)
        ).to eq OpenStruct.new(
             invitation: nil,
             errors: [
               {
                 path: %w[attributes email],
                 message: 'Sorry, that email address is already in use.'
               }
             ]
           )
      end

      it 'returns an error response if the email is the same as current users' do
        expect(
          subject.resolve(id: invitation.id, email: sender.email)
        ).to eq OpenStruct.new(
             invitation: nil,
             errors: [
               {
                 path: %w[attributes email],
                 message:
                   "Your partner's email cannot be your own email address."
               }
             ],
             pending_invitation_token: nil
           )
      end

      it 'returns an error if the email is invalid' do
        expect(
          subject.resolve(id: invitation.id, email: 'bademail@')
        ).to eq OpenStruct.new(
             invitation: nil,
             errors: [
               {
                 path: %w[attributes email],
                 message:
                   "Sorry, your partner's email must be a valid email address."
               }
             ]
           )
      end

      it 'returns an error if the email is too long' do
        expect(
          subject.resolve(
            id: invitation.id,
            email:
              'reallyreallyreallyreallyreallylongemailaddress@anemailprovider.net'
          )
        ).to eq OpenStruct.new(
             invitation: nil,
             errors: [
               {
                 path: %w[attributes email],
                 message:
                   "Sorry, your partner's email cannot be longer than 50 characters."
               }
             ]
           )
      end

      it 'updates the email if valid' do
        response = subject.resolve(id: invitation.id, email: 'test@user.com')
        expect(response[:invitation][:email]).to eq 'test@user.com'
      end

      it 'returns an error if the phone number is already used by an invitation thats not the users' do
        Invitation.create!(
          sender: create(:user),
          email: 'other@user.com',
          phone_number: '1111111111'
        )
        expect(
          subject.resolve(id: invitation.id, phone_number: '111-111-1111')
        ).to eq OpenStruct.new(
             invitation: nil,
             errors: [
               {
                 path: %w[attributes phoneNumber],
                 message: 'Is already in use'
               }
             ]
           )
      end

      it 'updates the phone_number if valid' do
        response =
          subject.resolve(id: invitation.id, phone_number: '111-111-1111')
        expect(response[:invitation][:phone_number]).to eq '1111111111'
      end

      it 'returns expected success args' do
        response = subject.resolve(id: invitation.id)
        expect(response[:invitation].id).to eq invitation.id
        expect(response[:errors]).to eq []
      end
    end
  end
end
