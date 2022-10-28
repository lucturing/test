require 'rails_helper'

describe Mutations::AbandonPassPhone do
  let!(:user) { create :user }
  let!(:invitation) { create :invitation, claim_token: '123abc', sender: user }
  let(:ctx) { { current_user: user } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  before do
    Mutations::InitiatePassPhone
      .new(object: nil, context: ctx, field: nil)
      .resolve(claim_token: '123abc')
  end

  it "deletes the user's partner" do
    expect(user.partner).to be_present

    expect { subject.resolve }.to(
      change { user.reload.partner }.from(a_kind_of(User)).to(nil)
    )
  end
end
