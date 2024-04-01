require 'rails_helper'

describe Resolvers::CheckEmailStatus do
  let(:context) { {} }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end
  let(:user) { build(:user) }
  let(:identity) do
    OpenStruct.new(id: SecureRandom.uuid, first_name: user.first_name)
  end

  let(:mock_found_user_response) do
    allow(Heimdall::User).to receive(:find_by_email).and_return(
      OpenStruct.new(data: identity)
    )
  end

  let(:mock_not_found_user_response) do
    allow(Heimdall::User).to receive(:find_by_email).and_return(
      OpenStruct.new(data: OpenStruct.new(error: 'User could not be found'))
    )
  end

  describe '#resolve' do
    context 'no matching email' do
      before { mock_not_found_user_response }

      it 'returns the expected empty response' do
        expect(subject.resolve(email: 'test@user.com')).to eq OpenStruct.new(
             authenticatable: false,
             registered: false,
             pending_invitation_token: nil,
             first_name: nil,
             partner_first_name: nil,
             pending_invitation_type: nil
           )
      end
    end

    context 'matching identity, not local' do
      before { mock_found_user_response }

      it 'returns the expected response' do
        expect(subject.resolve(email: user.email)).to eq OpenStruct.new(
             authenticatable: true,
             registered: false,
             pending_invitation_token: nil,
             first_name: identity.first_name,
             partner_first_name: nil,
             pending_invitation_type: nil
           )
      end
    end

    context 'matching local and identity user, no partner' do
      before do
        user.save
        mock_found_user_response
      end

      it 'returns the expected response' do
        expect(subject.resolve(email: user.email)).to eq OpenStruct.new(
             authenticatable: true,
             registered: true,
             pending_invitation_token: nil,
             first_name: user.first_name,
             partner_first_name: nil,
             pending_invitation_type: nil
           )
      end
    end

    context 'pending partner with no identity user' do
      before do
        mock_not_found_user_response
        user.update(
          pending_partner_first_name: 'C',
          pending_partner_last_name: 'J'
        )
      end
      let!(:invitation) do
        create(
          :invitation,
          email: build(:user).email,
          phone_number: build(:user).phone_number,
          sender: user,
          claimed_at: nil
        )
      end

      it 'returns the expected response' do
        expect(subject.resolve(email: invitation.email)).to eq OpenStruct.new(
             authenticatable: false,
             registered: false,
             pending_invitation_token: invitation.claim_token,
             first_name: user.pending_partner_first_name,
             partner_first_name: user.first_name,
             pending_invitation_type: 'new_account'
           )
      end

      it 'allows them through if waitlist is enabled' do
        allow(subject).to receive(:waitlist_enabled).and_return true
        expect(subject.resolve(email: invitation.email)).to eq OpenStruct.new(
             authenticatable: false,
             registered: false,
             pending_invitation_token: invitation.claim_token,
             first_name: user.pending_partner_first_name,
             partner_first_name: user.first_name,
             pending_invitation_type: 'new_account'
           )
      end
    end
  end
end
