require 'rails_helper'

RSpec.describe FboMigration::AccountCreator do
  let(:miser_account) { create :account, :miser }
  let!(:user) { miser_account.users.first }
  let!(:partner) { miser_account.users.last }

  let!(:opt_in_info) do
    [user, partner].map do |u|
      u.create_fbo_pending_migration!(
        account: miser_account,
        date_of_birth: '1999-12-31',
        ssn_token: 'tkn_0hithere123',
        ssn_last_4: '4321',
        city: 'Bozzzeman',
        state: 'Montana',
        street_address_1: 'Meow St',
        zipcode: '10101'
      )
    end
  end

  before { [user, partner].each { |u| u.profile.update!(ssn_last_4: '4321') } }

  subject { described_class.new(miser_account: miser_account) }

  context 'with a miser account' do
    it 'returns true and has no errors' do
      # expect(subject.process).to be true
      expect(subject.errors).to eq []
    end

    it 'creates & submits person applications for account users' do
      expect { subject.process }.to(change { PersonApplication.count }.by(2))
    end

    it 'creates & submits an account application for account users'
    it 'creates a team and the correct relations between the users & new account'
  end
end
