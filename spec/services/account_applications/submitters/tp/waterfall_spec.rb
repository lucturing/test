require 'rails_helper'

RSpec.describe AccountApplications::Tp::Waterfall, :include_vault_client do
  let!(:user) { create :user }
  let!(:partner) { create :user }
  let!(:pa1) do
    create :person_application,
           bank_client: :fbo,
           user: user,
           external_id: 'pa1'
  end
  let!(:pa2) do
    create :person_application,
           bank_client: :fbo,
           user: partner,
           external_id: 'pa2'
  end
  let(:aa) do
    obj = create(:account_application)
    obj.update(person_applications: [pa1, pa2])
    obj
  end

  subject { described_class.new(account_application: aa) }

  describe '#process' do
    context 'for a joint account' do
      context 'when no person apps have been kycd yet' do
      end
    end
  end
end
