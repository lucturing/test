require 'rails_helper'

RSpec.describe FboMigration::OptIn do
  include ActiveJob::TestHelper
  before { ActiveJob::Base.queue_adapter = :test }
  describe '#process' do
    let(:args) do
      {
        date_of_birth: '1986-11-08',
        ssn_token: 'tkn_12345abcdefg',
        ssn_last_4: '1234',
        city: 'Beverly Hills',
        state: 'California',
        street_address_1: '123 Main St',
        street_address_2: 'Apt 100',
        zipcode: '90210',
        mailing_city: 'Kingston',
        mailing_state: 'New York',
        mailing_street_address_1: '32 Cemetary Drive',
        mailing_street_address_2: 'Macaroni Flats',
        mailing_zipcode: '12486'
      }
    end

    let(:account) { create(:account, :miser) }
    let(:user) { account.users.first }
    let(:partner) { account.users.last }

    subject { described_class.new(user, args) }

    before { [user, partner].map { |u| u.update!(features: %w[fbo_opt_in]) } }

    context 'user does not have a pending migration yet' do
      it 'should create a pending migration with the right info' do
        expect { subject.process }.to(
          change { user.fbo_pending_migration }.from(nil)
        )
        expect(user.fbo_pending_migration).to have_attributes(
          account: user.main_account,
          status: 'unstarted',
          date_of_birth: '1986-11-08',
          ssn_token: 'tkn_12345abcdefg',
          ssn_last_4: '1234',
          city: 'Beverly Hills',
          state: 'California',
          street_address_1: '123 Main St',
          street_address_2: 'Apt 100',
          zipcode: '90210',
          mailing_city: 'Kingston',
          mailing_state: 'New York',
          mailing_street_address_1: '32 Cemetary Drive',
          mailing_street_address_2: 'Macaroni Flats',
          mailing_zipcode: '12486'
        )
      end

      context 'confirmation emails' do
        context 'all account owners have opted in' do
          let(:mailer) { double('mailer', deliver: true) }
          before do
            partner.create_fbo_pending_migration!(args.merge(account: account))
          end

          it 'sends an email to everyone on the account' do
            expect(FboOptInMailer).to receive(:whats_next)
              .with(user: user)
              .and_return(mailer)
            expect(FboOptInMailer).to receive(:whats_next)
              .with(user: partner)
              .and_return(mailer)

            subject.process

            expect(mailer).to have_received(:deliver).twice
          end
        end

        context 'all account owners have not yet opted in' do
          it 'does not send the confirmation email' do
            expect(FboOptInMailer).to_not receive(:whats_next)
            subject.process
          end
        end
      end

      context 'partner reminders' do
        let(:nowish) { Time.current.beginning_of_minute }

        it 'enqueues a job to remind the other account users to opt-in' do
          Timecop.freeze(nowish) do
            expect { subject.process }.to have_enqueued_job(
                Activity::ScheduleJob
              )
              .with(
                event_name: Activity::Accounts::FboReminder::EVENT,
                user_id: partner.id,
                meta: {
                  id: account.id
                }
              )
              .at(1.week.from_now)
          end
        end

        context 'partner does not require FBO opt-in' do
          let!(:parter_migration_data) do
            partner.create_fbo_pending_migration!(
              account: account,
              ssn_token: 'tkn_b3vr1y_hi11s_ch1hu4hu4',
              ssn_last_4: '6666',
              date_of_birth: '1999-12-31',
              city: 'Beverly Hills',
              state: 'California',
              street_address_1: 'W00F Bork St',
              street_address_2: 'Apt Chihuahua',
              zipcode: '90210'
            )
          end

          it 'does not enqueue a job to remind user' do
            expect { subject.process }.to_not(
              have_enqueued_job(Activity::ScheduleJob).with(
                event_name: Activity::Accounts::FboReminder::EVENT,
                user_id: partner.id,
                meta: {
                  id: account.id
                }
              )
            )
          end
        end
      end

      context 'only partial info provided' do
        let(:args) { { ssn_token: 'mxyzptlk' } }

        it 'creates the fbo_pending_migration with info provided' do
          expect { subject.process }.to(
            change { user.fbo_pending_migration }.from(nil)
          )
          expect(user.fbo_pending_migration).to have_attributes(
            account: user.main_account,
            date_of_birth: nil,
            ssn_token: 'mxyzptlk',
            ssn_last_4: nil,
            city: nil,
            state: nil,
            street_address_1: nil,
            street_address_2: nil,
            zipcode: nil,
            mailing_city: nil,
            mailing_state: nil,
            mailing_street_address_1: nil,
            mailing_street_address_2: nil,
            mailing_zipcode: nil
          )
        end
      end
    end

    context 'user already has a pending migration' do
      let(:nowish) { Time.current.beginning_of_minute }

      let!(:existing_fpm) do
        user.create_fbo_pending_migration!(
          account: user.main_account,
          date_of_birth: '1986-11-08',
          city: 'Beverly Hills',
          state: 'California',
          street_address_1: '123 Main St',
          street_address_2: 'Apt 100',
          zipcode: '90210',
          mailing_city: 'Brooklyn',
          mailing_state: 'New York',
          mailing_street_address_1: '317 Noodle Row',
          mailing_street_address_2: 'Apt Cheese',
          mailing_zipcode: '11231'
        )
      end

      before { Timecop.freeze(nowish) }
      after { Timecop.return }

      it 'should update the existing record with the right info' do
        expect { subject.process }.to(
          change do
              existing_fpm.reload.attributes.except(
                'created_at',
                'user_id',
                'updated_at',
                'account_id',
                'id'
              )
            end
            .from(
              {
                status: 'unstarted',
                completed_at: nil,
                date_of_birth: '1986-11-08',
                ssn_token: nil,
                ssn_last_4: nil,
                city: 'Beverly Hills',
                state: 'California',
                street_address_1: '123 Main St',
                street_address_2: 'Apt 100',
                zipcode: '90210',
                mailing_city: 'Brooklyn',
                mailing_state: 'New York',
                mailing_street_address_1: '317 Noodle Row',
                mailing_street_address_2: 'Apt Cheese',
                mailing_zipcode: '11231'
              }.stringify_keys
            )
            .to(
              {
                status: 'unstarted',
                completed_at: nowish,
                date_of_birth: '1986-11-08',
                ssn_token: 'tkn_12345abcdefg',
                ssn_last_4: '1234',
                city: 'Beverly Hills',
                state: 'California',
                street_address_1: '123 Main St',
                street_address_2: 'Apt 100',
                zipcode: '90210',
                mailing_city: 'Kingston',
                mailing_state: 'New York',
                mailing_street_address_1: '32 Cemetary Drive',
                mailing_street_address_2: 'Macaroni Flats',
                mailing_zipcode: '12486'
              }.stringify_keys
            )
        )
      end

      context 'only partial info provided' do
        let(:args) do
          { ssn_token: 'mxyzptlk', zipcode: nil, date_of_birth: nil }
        end

        it 'creates the fbo_pending_migration with info provided' do
          expect { subject.process }.to(
            change do
                existing_fpm.reload.attributes.except(
                  'created_at',
                  'updated_at',
                  'user_id',
                  'account_id',
                  'status',
                  'id'
                )
              end
              .from(
                {
                  completed_at: nil,
                  date_of_birth: '1986-11-08',
                  ssn_token: nil,
                  ssn_last_4: nil,
                  city: 'Beverly Hills',
                  state: 'California',
                  street_address_1: '123 Main St',
                  street_address_2: 'Apt 100',
                  zipcode: '90210',
                  mailing_city: 'Brooklyn',
                  mailing_state: 'New York',
                  mailing_street_address_1: '317 Noodle Row',
                  mailing_street_address_2: 'Apt Cheese',
                  mailing_zipcode: '11231'
                }.stringify_keys
              )
              .to(
                {
                  completed_at: nil,
                  date_of_birth: '1986-11-08',
                  ssn_token: 'mxyzptlk',
                  ssn_last_4: nil,
                  city: 'Beverly Hills',
                  state: 'California',
                  street_address_1: '123 Main St',
                  street_address_2: 'Apt 100',
                  zipcode: '90210',
                  mailing_city: 'Brooklyn',
                  mailing_state: 'New York',
                  mailing_street_address_1: '317 Noodle Row',
                  mailing_street_address_2: 'Apt Cheese',
                  mailing_zipcode: '11231'
                }.stringify_keys
              )
          )
        end
      end
    end

    context 'user does not have a miser account' do
      let(:user) { create :user, :with_account, account_bank_client: 'fbo' }

      it 'does not create a pending migration record' do
        expect { subject.process }.to_not(change { FboPendingMigration.count })
        expect(subject.errors).to eq([{ account: ['must exist'] }])
      end

      context 'user has an fbo account and a pending migration for a miser account' do
        let!(:miser_account) { create :account, bank_client: 'miser' }

        before do
          Accounts::OwnerAssigner.new(
            account: miser_account,
            user: user,
            async_owner_sync: true
          ).process

          user.create_fbo_pending_migration!(account: miser_account)
        end

        it 'does not create a pending migration record for the FBO account' do
          expect { subject.process }.to_not(
            change { FboPendingMigration.count }
          )
          expect(subject.errors).to eq([])
        end
      end
    end
  end
end
