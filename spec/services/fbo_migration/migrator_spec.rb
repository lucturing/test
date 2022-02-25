# DEPRECATED: Retaining as reference for future account migrations

require 'rails_helper'

RSpec.describe FboMigration::Migrator do
  # let(:user) { create :user }
  # let(:fbo_account) { create :account, owners: [user], team: create(:team) }
  # let!(:miser_account) do
  #   create :account,
  #          :miser,
  #          owners: [user],
  #          migrated_to: fbo_account,
  #          team: create(:team)
  # end
  # subject { described_class.new(user: user, status: status) }
  # context 'without an existing FBO pending migration' do
  #   let(:status) { FboPendingMigration.statuses[:unstarted] }
  #   it 'raises an error' do
  #     expect { subject.process }.to raise_error(
  #       FboMigration::Error,
  #       "User #{user.id} has not yet opted in"
  #     )
  #   end
  # end
  # context 'with an opted-in FBO migration' do
  #   let!(:migration) do
  #     user.create_fbo_pending_migration(
  #       account: miser_account,
  #       ssn_token: 'tkn_1234567890',
  #       ssn_last_4: '4321'
  #     )
  #   end
  #   describe 'simple status update' do
  #     let(:status) { FboPendingMigration.statuses[:started] }
  #     it 'updates the FboPendingMigration status' do
  #       expect { subject.process }.to(
  #         change { migration.status }.from('unstarted').to('started')
  #       )
  #     end
  #   end
  #   describe 'settings migration' do
  #     let(:status) { FboPendingMigration.statuses[:settings_started] }
  #     it 'calls the settings migrator' do
  #       expect(FboMigration::Migrators::Settings).to receive(:new)
  #         .with(user: user, from_account: miser_account)
  #         .and_call_original
  #       expect_any_instance_of(FboMigration::Migrators::Settings).to receive(
  #         :process
  #       ).and_call_original
  #       subject.process
  #     end
  #   end
  #   describe 'funding migration' do
  #     let(:status) { FboPendingMigration.statuses[:funding_started] }
  #     it 'calls the funding migrator' do
  #       expect(FboMigration::Migrators::Funding).to receive(:new)
  #         .with(user: user, from_account: miser_account, status: status)
  #         .and_call_original
  #       expect_any_instance_of(FboMigration::Migrators::Funding).to receive(
  #         :process
  #       ).and_call_original
  #       subject.process
  #     end
  #   end
  #   describe 'move money' do
  #     let(:status) { FboPendingMigration.statuses[:move_money_started] }
  #     it 'calls the money migrator' do
  #       expect(FboMigration::Migrators::MoveMoney).to receive(:new)
  #         .with(user: user, from_account: miser_account)
  #         .and_call_original
  #       expect_any_instance_of(FboMigration::Migrators::MoveMoney).to receive(
  #         :process
  #       ).and_call_original
  #       subject.process
  #     end
  #   end
  #   describe 'limiting old team' do
  #     let(:status) { FboPendingMigration.statuses[:move_money_completed] }
  #     it 'sets the old team to limited' do
  #       expect { subject.process }.to change {
  #           miser_account.team.feature_limited
  #         }
  #         .from(false)
  #         .to(true)
  #     end
  #   end
  #   describe 'unknown' do
  #     let(:status) { 'lolwat' }
  #     it 'raises an error' do
  #       expect { subject.process }.to raise_error ArgumentError,
  #                   "'lolwat' is not a valid status"
  #     end
  #   end
  # end
end
