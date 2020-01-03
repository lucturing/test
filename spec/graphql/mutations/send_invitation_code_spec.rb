require 'rails_helper'

describe Mutations::SendInvitationCode do
  let(:tmp_user) { build(:user) }
  let(:user) do
    create(
      :user,
      pending_partner_first_name: tmp_user.first_name,
      pending_partner_last_name: tmp_user.last_name,
      pending_relationship_status: 'married'
    )
  end
  let!(:invitation) do
    create(
      :invitation,
      sender: user,
      email: tmp_user.email,
      phone_number: tmp_user.phone_number,
      claimed_at: nil
    )
  end

  let(:ctx) { { } }
  let(:subject) do
    described_class.new(
      object: nil,
      context: ctx,
      field: nil
    )
  end

  let(:resolve) do
    subject.resolve(claim_token: invitation.claim_token)
  end

  describe '#resolve' do
    it 'tells the invitation to roll the code and deliver it' do
      expect(invitation).to receive(:roll_verification_code)
      expect(invitation).to receive(:deliver_sms).and_return true
      expect(Invitation).to receive(:find_by).with(
        claim_token: invitation.claim_token
      ).and_return invitation
      expect(resolve).to eq OpenStruct.new(
        ok: true,
        errors: []
      )
    end

    it 'returns an error response if the claim token doesnt exist' do
      expect(subject.resolve(claim_token: '1234')).to eq OpenStruct.new(
        ok: false,
        errors: [{
          path: ['attributes', 'claimToken'],
          message: 'does not exist'
        }]
      )
    end

    it 'returns an error response if the sms cant be delivered' do
      expect(invitation).to receive(:deliver_sms).and_return false
      expect(Invitation).to receive(:find_by).with(
        claim_token: invitation.claim_token
      ).and_return invitation
      expect(resolve).to eq OpenStruct.new(
        ok: false,
        errors: [{
          path: ['attributes', 'claimToken'],
          message: 'could not send code'
        }]
      )
    end
  end
end