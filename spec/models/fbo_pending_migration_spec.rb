require 'rails_helper'

RSpec.describe FboPendingMigration, type: :model do
  it { should belong_to(:user) }
  it { should belong_to(:account) }

  describe 'completion timestamp recording' do
    let!(:record) do
      described_class.create(account: create(:account), user: create(:user))
    end
    let(:nowish) { Time.current.beginning_of_minute }
    it 'records completion timestamp once all required fields are filled' do
      Timecop.freeze(nowish) do
        expect { record.update!(date_of_birth: '1999-09-09') }.to_not(
          change { record.reload.completed_at }.from(nil)
        )
        expect do
          record.update!(
            ssn_token: 'tkn_12345',
            ssn_last_4: '1234',
            city: 'New York',
            state: 'New York',
            street_address_1: '123 Wow St',
            zipcode: '12345'
          )
        end.to(change { record.reload.completed_at }.from(nil).to(nowish))
      end
    end
  end

  describe '#complete?' do
    it 'is false when all fields are nil' do
      expect(described_class.new.complete?).to be false
    end

    it 'is false when not all required fields are filled' do
      expect(
        described_class.create(
          user: create(:user), city: 'Neu Yerk Chitty', ssn_last_4: '5432'
        ).complete?
      ).to be false
    end

    it 'is true when all required fields are filled' do
      expect(
        described_class.create(
          user: create(:user),
          date_of_birth: '1999-12-31',
          ssn_token: 'tkn_12345',
          ssn_last_4: '1234',
          city: 'New York',
          state: 'New York',
          street_address_1: '123 Wow St',
          zipcode: '12345',
          mailing_city: 'New York',
          mailing_state: 'New York',
          mailing_street_address_1: '123 Wow St',
          mailing_zipcode: '12345'
        ).complete?
      ).to be true
    end
  end
end
