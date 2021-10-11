# == Schema Information
#
# Table name: fbo_pending_migrations
#
#  id                       :bigint           not null, primary key
#  city                     :string
#  completed_at             :datetime
#  date_of_birth            :string
#  mailing_city             :string
#  mailing_state            :string
#  mailing_street_address_1 :string
#  mailing_street_address_2 :string
#  mailing_zipcode          :string
#  ssn_last_4               :string
#  ssn_token                :string
#  state                    :string
#  status                   :string           default("unstarted"), not null
#  street_address_1         :string
#  street_address_2         :string
#  zipcode                  :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :integer
#  user_id                  :bigint
#
# Indexes
#
#  index_fbo_pending_migrations_on_user_id  (user_id)
#
require 'rails_helper'

RSpec.describe FboPendingMigration, type: :model do
  it { should belong_to(:user) }
  it { should belong_to(:account) }
  it do
    should define_enum_for(:status)
             .with_values(
               unstarted: 'unstarted',
               started: 'started',
               account_creation_error: 'account_creation_error',
               card_activated: 'card_activated',
               settings_started: 'settings_started',
               settings_completed: 'settings_completed',
               settings_error: 'settings_error',
               funding_started: 'funding_started',
               funding_completed: 'funding_completed',
               funding_error: 'funding_error',
               partner_funding_started: 'partner_funding_started',
               partner_funding_completed: 'partner_funding_completed',
               partner_funding_error: 'partner_funding_error',
               move_money_started: 'move_money_started',
               move_money_completed: 'move_money_completed',
               move_money_error: 'move_money_error',
               completed: 'completed',
               partner_completed: 'partner_completed'
             )
             .backed_by_column_of_type(:string)
  end

  describe '#mark_opt_in_complete' do
    let(:user) { create(:user) }
    let(:partner) { create(:user) }
    let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
    let(:miser) { create(:account, :miser, owners: [user, partner]) }

    it 'doesnt auto-enqueue generation if the users partner hasnt started' do
      record = described_class.create(account: miser, user: user)
      expect(FboMigration::AccountCreatorJob).to_not receive(:perform_later)
      record.mark_opt_in_complete
      expect(record.completed_at).to_not eq nil
    end

    it 'doesnt auto-enqueue generation if the users partner has started but not completed' do
      partner_record = described_class.create(account: miser, user: partner)
      record = described_class.create(account: miser, user: user)
      expect(FboMigration::AccountCreatorJob).to_not receive(:perform_later)
      record.mark_opt_in_complete
      expect(record.completed_at).to_not eq nil
    end

    it 'auto-enqueues generation if the users partner has completed' do
      partner_record =
        described_class.create(
          account: miser,
          user: partner,
          completed_at: Time.current,
          status: 'unstarted'
        )
      record =
        described_class.create(account: miser, user: user, status: 'unstarted')
      expect(FboMigration::AccountCreatorJob).to receive(:perform_later).with(
        account_id: miser.id
      )
      record.mark_opt_in_complete
      expect(record.completed_at).to_not eq nil
    end
  end

  describe 'default #status' do
    it 'is "unstarted"' do
      new_record = described_class.new
      expect(new_record.unstarted?).to be true
      expect(new_record.status).to eq 'unstarted'
    end
  end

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
        expect { record.update!(ssn_token: 'tkn_12345', ssn_last_4: '1234') }
          .to(change { record.reload.completed_at }.from(nil).to(nowish))
      end
    end
  end

  describe '#opt_in_complete?' do
    it 'is false when all fields are nil' do
      expect(described_class.new.opt_in_complete?).to be false
    end

    it 'is false when not all required fields are filled' do
      expect(
        described_class.create(
          user: create(:user),
          city: 'Neu Yerk Chitty',
          ssn_last_4: '5432'
        ).opt_in_complete?
      ).to be false
    end

    it 'is true when all required fields are filled' do
      expect(
        described_class.create(
          user: create(:user),
          ssn_token: 'tkn_12345',
          ssn_last_4: '1234'
        ).opt_in_complete?
      ).to be true
    end
  end

  describe '#address_fields' do
    let(:address_fields) do
      {
        city: 'City',
        state: 'State',
        street_address_1: '123 Main St',
        street_address_2: 'Apt B',
        zipcode: '12345',
        mailing_city: 'Mailing City',
        mailing_state: 'Mailing State',
        mailing_street_address_1: '123 Mailing St',
        mailing_street_address_2: 'Apt MAIL',
        mailing_zipcode: '54321'
      }
    end
    let!(:user) { create :user, :with_account }
    let(:profile) { user.profile }
    let(:migration) do
      user.create_fbo_pending_migration(account: user.main_account)
    end

    before { profile.update!(address_fields) }

    context 'no fields differ from profile' do
      it 'returns what the profile specifies' do
        expect(migration.address_fields).to eq(
          city: 'City',
          state: 'State',
          street_address_1: '123 Main St',
          street_address_2: 'Apt B',
          zipcode: '12345',
          mailing_city: 'Mailing City',
          mailing_state: 'Mailing State',
          mailing_street_address_1: '123 Mailing St',
          mailing_street_address_2: 'Apt MAIL',
          mailing_zipcode: '54321'
        )
      end
    end

    context 'new residential address information' do
      let(:migration) do
        user.create_fbo_pending_migration(
          account: user.main_account,
          city: 'Washington DC',
          state: 'District of Columbia',
          street_address_1: '16 Pennsylvania Ave',
          street_address_2: nil,
          zipcode: '54321',
          mailing_city: nil,
          mailing_state: nil,
          mailing_street_address_1: nil,
          mailing_street_address_2: nil,
          mailing_zipcode: nil
        )
      end

      it 'returns what the migration specifies w/ fallback to profile' do
        expect(migration.address_fields).to eq(
          city: 'Washington DC',
          state: 'District of Columbia',
          street_address_1: '16 Pennsylvania Ave',
          street_address_2: nil,
          zipcode: '54321',
          mailing_city: 'Mailing City',
          mailing_state: 'Mailing State',
          mailing_street_address_1: '123 Mailing St',
          mailing_street_address_2: 'Apt MAIL',
          mailing_zipcode: '54321'
        )
      end
    end

    context 'new mailing address information' do
      let(:migration) do
        user.create_fbo_pending_migration(
          account: user.main_account,
          city: nil,
          state: nil,
          street_address_1: nil,
          street_address_2: nil,
          zipcode: nil,
          mailing_city: 'The Golden City',
          mailing_state: 'Wakanda',
          mailing_street_address_1: "T'Chaka Path",
          mailing_street_address_2: nil,
          mailing_zipcode: '00001'
        )
      end

      it 'returns what the migration specifies w/ fallback to profile' do
        expect(migration.address_fields).to eq(
          city: 'City',
          state: 'State',
          street_address_1: '123 Main St',
          street_address_2: 'Apt B',
          zipcode: '12345',
          mailing_city: 'The Golden City',
          mailing_state: 'Wakanda',
          mailing_street_address_1: "T'Chaka Path",
          mailing_street_address_2: nil,
          mailing_zipcode: '00001'
        )
      end
    end
  end
end
