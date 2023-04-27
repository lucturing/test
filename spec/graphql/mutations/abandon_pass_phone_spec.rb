require 'rails_helper'

describe Mutations::AbandonPassPhone do
  let!(:user) { create :user }
  let!(:invitation) { create :invitation, claim_token: '123abc', sender: user }
  let(:ctx) { { current_user: user } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  before do
    allow(Heimdall::User).to receive(:find_by_email).and_return(
      OpenStruct.new(data: OpenStruct.new)
    )
    allow(Heimdall::User).to receive(:create).and_return(
      OpenStruct.new(data: OpenStruct.new(id: SecureRandom.uuid))
    )
    Mutations::InitiatePassPhone
      .new(object: nil, context: ctx, field: nil)
      .resolve(claim_token: '123abc')
    user.onboarding_partner.update(identity_id: 'abc123')
  end

  it "deletes the user's partner" do
    expect(Heimdall::User).to receive(:destroy).with('abc123')
    expect(user.onboarding_partner).to be_present
    subject.resolve

    # have to redo lookup - onboarding partner is memoized
    expect(User.find(user.id).onboarding_partner).to be_nil
  end
end
