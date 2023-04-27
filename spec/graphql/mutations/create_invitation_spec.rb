require 'rails_helper'

describe Mutations::CreateInvitation do
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:pending_email) { build(:user).email }
  let(:pending_phone_number) { build(:user).phone_number }
  let(:resolve) do
    subject.resolve(email: pending_email, phone_number: pending_phone_number)
  end

  let(:user) do
    build(:user, email: pending_email, phone_number: pending_phone_number)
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
  let(:mock_not_found_user_response) do
    allow(Heimdall::User).to receive(:find_by_email).and_return(
      OpenStruct.new(data: OpenStruct.new)
    )
  end

  let(:mock_not_found_by_phone_response) do
    allow(Heimdall::User).to receive(:find_by_phone_number).and_return(
      OpenStruct.new(data: OpenStruct.new)
    )
  end

  let(:mock_found_by_phone_response) do
    allow(Heimdall::User).to receive(:find_by_phone_number).and_return(
      OpenStruct.new(data: identity)
    )
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns the expected error response' do
        expect(resolve).to eq OpenStruct.new(
             invitation: nil,
             errors: [
               { path: %w[attributes user], message: 'Must be signed in' }
             ],
             pending_invitation_token: nil
           )
      end
    end

    context 'with an authenticated user' do
      let(:user) { create(:user) }
      let(:ctx) { { current_user: user } }

      it 'returns an error if the user already has a partner' do
        Relationship.create_couple(user: user, partner: create(:user))
        expect(resolve).to eq OpenStruct.new(
             invitation: nil,
             errors: [
               { path: %w[attributes user], message: 'Already has a partner' }
             ],
             pending_invitation_token: nil
           )
      end

      it 'sets the pending user information' do
        mock_not_found_user_response
        mock_not_found_by_phone_response
        expect(user.pending_partner_first_name).to eq nil
        expect(user.pending_partner_last_name).to eq nil
        expect(user.pending_relationship_status).to eq nil
        subject.resolve(
          email: pending_email,
          phone_number: pending_phone_number,
          pending_partner_first_name: "Mc'Tavish",
          pending_partner_last_name: "Mc'Daisy",
          pending_relationship_status: 'married'
        )
        user.reload
        expect(user.pending_partner_first_name).to eq "Mc'Tavish"
        expect(user.pending_partner_last_name).to eq "Mc'Daisy"
        expect(user.pending_relationship_status).to eq 'married'
      end

      it 'creates an invitation with expected params' do
        mock_not_found_user_response
        mock_not_found_by_phone_response
        expect { resolve }.to change(Invitation, :count).by(1)
        inv = user.invitations.last
        expect(inv.sender).to eq user
        expect(inv.email).to eq pending_email
        expect(inv.phone_number).to eq pending_phone_number
      end

      it 'returns expected success args' do
        mock_not_found_user_response
        mock_not_found_by_phone_response
        response = resolve
        inv = user.invitations.last
        expect(response).to eq OpenStruct.new(
             invitation: inv,
             errors: [],
             pending_invitation_token: nil
           )
      end

      it 'returns the activerecord errors if the invitation cant be saved' do
        mock_not_found_user_response
        mock_not_found_by_phone_response
        expect_any_instance_of(Invitation).to receive(:persisted?)
          .at_least(1)
          .times.and_return false
        expect(resolve).to eq OpenStruct.new(
             invitation: nil,
             errors: [],
             pending_invitation_token: nil
           )
      end

      it 'returns an error response if the email has already been invited before not by the user' do
        mock_not_found_user_response
        mock_not_found_by_phone_response
        rando = create(:user)
        Invitation.create(
          sender: rando,
          email: pending_email,
          phone_number: '1231231234'
        )
        expect(resolve).to eq OpenStruct.new(
             invitation: nil,
             errors: [
               {
                 path: %w[attributes email],
                 message: 'Has been previously invited'
               }
             ],
             pending_invitation_token: nil
           )
      end

      it 'updates the phone number if the email has already been invited before by the user' do
        mock_not_found_user_response
        mock_not_found_by_phone_response
        inv =
          Invitation.create(
            sender: user,
            email: pending_email,
            phone_number: '1231231235'
          )
        expect(inv.phone_number).to_not eq pending_phone_number
        expect(resolve).to eq OpenStruct.new(
             invitation: inv.reload,
             errors: [],
             pending_invitation_token: nil
           )
        expect(inv.phone_number).to eq pending_phone_number
      end

      it 'returns an error response if the phone number has been used before' do
        mock_not_found_user_response
        mock_not_found_by_phone_response
        user.save
        Invitation.create!(
          sender: create(:user),
          email: build(:user).email,
          phone_number: pending_phone_number
        )
        expect(resolve).to eq OpenStruct.new(
             invitation: nil,
             errors: [
               {
                 path: %w[attributes phoneNumber],
                 message: 'Has been previously invited'
               }
             ],
             pending_invitation_token: nil
           )
      end

      it 'updates the email if the phone number has already been invited before by the user but not claimed' do
        mock_not_found_user_response
        mock_not_found_by_phone_response
        inv =
          Invitation.create(
            sender: user,
            email: 'test@user.com',
            phone_number: pending_phone_number
          )
        expect(inv.email).to_not eq pending_email
        expect(resolve).to eq OpenStruct.new(
             invitation: inv.reload,
             errors: [],
             pending_invitation_token: nil
           )
        expect(inv.email).to eq pending_email
      end

      it 'returns an error response if the email is the same as current users' do
        mock_not_found_by_phone_response
        mock_not_found_user_response
        expect(
          subject.resolve(email: user.email, phone_number: pending_phone_number)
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

      it 'returns an error response if the email is empty' do
        mock_not_found_by_phone_response
        mock_not_found_user_response
        expect(
          subject.resolve(email: '', phone_number: pending_phone_number)
        ).to eq OpenStruct.new(
             invitation: nil,
             errors: [
               {
                 path: %w[attributes email],
                 message: "Sorry, your partner's email cannot be blank."
               }
             ],
             pending_invitation_token: nil
           )
      end

      it 'returns an error response if the email is invalid format' do
        mock_not_found_by_phone_response
        mock_not_found_user_response
        expect(
          subject.resolve(
            email: 'notvalid.com',
            phone_number: pending_phone_number
          )
        ).to eq OpenStruct.new(
             invitation: nil,
             errors: [
               {
                 path: %w[attributes email],
                 message:
                   "Sorry, your partner's email must be a valid email address."
               }
             ],
             pending_invitation_token: nil
           )
      end

      it 'returns an error response if the phone number is empty' do
        expect(
          subject.resolve(email: pending_email, phone_number: '')
        ).to eq OpenStruct.new(
             invitation: nil,
             errors: [
               { path: %w[attributes phoneNumber], message: 'Is invalid' }
             ],
             pending_invitation_token: nil
           )
      end

      it 'returns an error response if the pending partner first name has numbers' do
        expect(
          subject.resolve(
            email: pending_email,
            phone_number: pending_phone_number,
            pending_partner_first_name: 'Kevin2'
          )
        ).to eq OpenStruct.new(
             invitation: nil,
             pending_invitation_token: nil,
             errors: [
               {
                 path: %w[attributes firstName],
                 message:
                   "Sorry, your partner's first name can only contain letters, apostrophes or dashes."
               }
             ]
           )
      end

      it 'returns an error response if the pending partner last name has numbers' do
        expect(
          subject.resolve(
            email: pending_email,
            phone_number: pending_phone_number,
            pending_partner_last_name: 'Kevin2'
          )
        ).to eq OpenStruct.new(
             invitation: nil,
             pending_invitation_token: nil,
             errors: [
               {
                 path: %w[attributes lastName],
                 message:
                   "Sorry, your partner's last name can only contain letters, apostrophes or dashes."
               }
             ]
           )
      end
    end
  end
end
