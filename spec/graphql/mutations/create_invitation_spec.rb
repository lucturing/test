require 'rails_helper'

describe Mutations::CreateInvitation do
  let(:subject) do
    described_class.new(
      object: nil,
      context: ctx,
      field: nil
    )
  end

  let(:pending_email) { build(:user).email }
  let(:pending_phone_number) { build(:user).phone_number }
  let(:resolve) { subject.resolve(email: pending_email, phone_number: pending_phone_number) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { { } }

      it 'returns the expected error response' do
        expect(resolve).to eq OpenStruct.new(
          invitation: nil,
          errors: [{
            path: ['attributes', 'user'],
            message: 'must be signed in'
          }]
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
          errors: [{
            path: ['attributes', 'user'],
            message: 'already has a partner'
          }]
        )
      end

      it 'sets the pending user information' do
        expect(user.pending_partner_first_name).to eq nil
        expect(user.pending_partner_last_name).to eq nil
        expect(user.pending_relationship_status).to eq nil
        subject.resolve(
          email: pending_email,
          phone_number: pending_phone_number,
          pending_partner_first_name: 'Pending',
          pending_partner_last_name: 'Partner',
          pending_relationship_status: 'married'
        )
        user.reload
        expect(user.pending_partner_first_name).to eq 'Pending'
        expect(user.pending_partner_last_name).to eq 'Partner'
        expect(user.pending_relationship_status).to eq 'married'
      end

      it 'creates an invitation with expected params' do
        expect{ resolve }.to change(Invitation, :count).by(1)
        inv = user.invitations.last
        expect(inv.sender).to eq user
        expect(inv.email).to eq pending_email
        expect(inv.phone_number).to eq pending_phone_number
      end

      it 'returns expected success args' do
        response = resolve
        inv = user.invitations.last
        expect(response).to eq OpenStruct.new(
          invitation: inv,
          errors: []
        )
      end

      it 'returns the activerecord errors if the invitation cant be saved' do
        expect_any_instance_of(Invitation).to receive(:persisted?).and_return false
        expect(resolve).to eq OpenStruct.new(
          invitation: nil,
          errors: []
        )
      end

      it 'returns an error response if the email has already been used before' do
        rando = create(:user)
        Invitation.create(sender: rando, email: pending_email, phone_number: '1231231234')
        expect(resolve).to eq OpenStruct.new(
          invitation: nil,
          errors: [{
            path: ['attributes', 'email'],
            message: 'has been previously invited'
          }]
        )
      end

      it 'returns an error response if the email has been used before' do
        rando = create(:user)
        Invitation.create(sender: rando, email: 'random@email.com', phone_number: pending_phone_number)
        expect(resolve).to eq OpenStruct.new(
          invitation: nil,
          errors: [{
            path: ['attributes', 'phoneNumber'],
            message: 'has been previously invited'
          }]
        )
      end

      it 'returns an error response if the email is empty' do
        expect(subject.resolve(email: '', phone_number: pending_phone_number)).to eq OpenStruct.new(
          invitation: nil,
          errors: [{
            path: ['attributes', 'email'],
            message: 'is invalid'
          }]
        )
      end

      it 'returns an error response if the email is invalid format' do
        expect(subject.resolve(email: 'notvalid.com', phone_number: pending_phone_number)).to eq OpenStruct.new(
          invitation: nil,
          errors: [{
            path: ['attributes', 'email'],
            message: 'is invalid'
          }]
        )
      end

      it 'returns an error response if the phone number is empty' do
        expect(subject.resolve(email: pending_email, phone_number: '')).to eq OpenStruct.new(
          invitation: nil,
          errors: [{
            path: ['attributes', 'phoneNumber'],
            message: 'is invalid'
          }]
        )
      end
    end
  end
end