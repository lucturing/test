require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::User do
  let(:admin) { create(:admin) }
  let!(:user) { create :user, :with_partner }
  let!(:partner) { user.onboarding_partner }

  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:context) { { current_admin: nil } }

      it 'returns an empty response' do
        expect(subject.resolve(id: user.id)).to be_nil
      end
    end

    context 'with an authenticated user' do
      let(:context) { { current_admin: admin } }

      it 'returns the specified user' do
        obj = subject.resolve(id: user.id)
        expect(obj).to have_attributes(
          id: user.id,
          onboarding_partner: an_object_having_attributes(id: partner.id)
        )
      end
    end
  end
end
