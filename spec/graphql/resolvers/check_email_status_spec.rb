require 'rails_helper'

describe Resolvers::CheckEmailStatus do
  let(:context) { {} }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'no matching email' do
      it 'returns the expected empty response' do
        expect(subject.resolve(email: 'test@user.com')).to eq OpenStruct.new(
             authenticatable: false,
             registered: false,
             pending_invitation_token: nil,
             first_name: nil,
             partner_first_name: nil,
             beta_listed: true
           )
      end

      it 'returns that theyre not beta listed if enabled' do
        expect(subject).to receive(:waitlist_enabled).and_return true
        expect(subject.resolve(email: 'test@user.com')).to eq OpenStruct.new(
             authenticatable: false,
             registered: false,
             pending_invitation_token: nil,
             first_name: nil,
             partner_first_name: nil,
             beta_listed: false
           )
      end
    end

    context 'matching pfm user, not local' do
      let(:pfm_user) { create(:pfm_user) }

      it 'returns the expected response' do
        expect(subject.resolve(email: pfm_user.email)).to eq OpenStruct.new(
             authenticatable: true,
             registered: false,
             pending_invitation_token: nil,
             first_name: pfm_user.first_name,
             partner_first_name: nil,
             beta_listed: true
           )
      end

      it 'returns that theyre not beta listed if enabled' do
        expect(subject).to receive(:waitlist_enabled).and_return true
        expect(subject.resolve(email: pfm_user.email)).to eq OpenStruct.new(
             authenticatable: true,
             registered: false,
             pending_invitation_token: nil,
             first_name: pfm_user.first_name,
             partner_first_name: nil,
             beta_listed: false
           )
      end
    end

    context 'matching local and pfm user, no partner' do
      let(:pfm_user) { create(:pfm_user) }
      let!(:user) { create(:user, pfm_user: pfm_user) }

      it 'returns the expected response' do
        expect(subject.resolve(email: pfm_user.email)).to eq OpenStruct.new(
             authenticatable: true,
             registered: true,
             pending_invitation_token: nil,
             first_name: user.first_name,
             partner_first_name: nil,
             beta_listed: true
           )
      end

      it 'returns the expected response if waitlist is enabled' do
        allow(subject).to receive(:waitlist_enabled).and_return true
        expect(subject.resolve(email: pfm_user.email)).to eq OpenStruct.new(
             authenticatable: true,
             registered: true,
             pending_invitation_token: nil,
             first_name: user.first_name,
             partner_first_name: nil,
             beta_listed: true
           )
      end
    end

    context 'pending partner with no pfm user' do
      let(:pfm_user) { create(:pfm_user) }
      let!(:user) do
        create(
          :user,
          pfm_user: pfm_user,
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
             beta_listed: true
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
             beta_listed: true
           )
      end
    end

    context 'pending partner with existing pfm user' do
      let(:pfm_user) { create(:pfm_user) }
      let!(:user) do
        create(
          :user,
          pfm_user: pfm_user,
          pending_partner_first_name: 'C',
          pending_partner_last_name: 'J'
        )
      end
      let(:pending_pfm_user) { create(:pfm_user) }
      let!(:invitation) do
        create(
          :invitation,
          email: pending_pfm_user.email,
          phone_number: pending_pfm_user.phone_number,
          sender: user,
          claimed_at: nil
        )
      end

      it 'returns the expected response' do
        expect(subject.resolve(email: invitation.email)).to eq OpenStruct.new(
             authenticatable: true,
             registered: false,
             pending_invitation_token: invitation.claim_token,
             first_name: user.pending_partner_first_name,
             partner_first_name: user.first_name,
             beta_listed: true
           )
      end

      it 'allows them through if waitlist is enabled' do
        allow(subject).to receive(:waitlist_enabled).and_return true
        expect(subject.resolve(email: invitation.email)).to eq OpenStruct.new(
             authenticatable: true,
             registered: false,
             pending_invitation_token: invitation.claim_token,
             first_name: user.pending_partner_first_name,
             partner_first_name: user.first_name,
             beta_listed: true
           )
      end
    end
  end
end
