RSpec.shared_examples 'a migratable model' do
  it 'can be migrated to a model of the same class' do
    expect {
      first_record.record_migration!(to: second_record)
    }.to_not raise_error
    expect(first_record.reload.migrated_to).to eq second_record
  end

  it 'can be migrated from a model of the same class' do
    expect {
      first_record.record_migration!(from: second_record)
    }.to_not raise_error
    expect(first_record.reload.migrated_from).to eq second_record
  end

  it 'cannot be migrated to a model that already has a migration to it' do
    second_record.record_migration!(to: create(:account))
    expect {
      first_record.record_migration!(from: second_record)
    }.to raise_error(
      Migratable::InvalidMigration,
      "Cannot migrate from Account #{
        second_record.id
      }, which already has a migrated_to recorded"
    )
    expect(first_record.reload.migrated_from).to be_nil
  end

  it 'cannot be migrated from a model that already has a migration from it' do
    second_record.record_migration!(from: create(:account))
    expect { first_record.record_migration!(to: second_record) }.to raise_error(
      Migratable::InvalidMigration,
      "Cannot migrate to Account #{
        second_record.id
      }, which already has a migrated_from recorded"
    )
    expect(first_record.reload.migrated_to).to be_nil
  end

  it 'does not allow migrated_from and migrated_to to be the same' do
    first_record.record_migration!(from: second_record)
    expect { first_record.record_migration!(to: second_record) }.to raise_error(
      Migratable::InvalidMigration,
      "Validation failed: Migrated to can't be the same as migrated_from"
    )
    expect(first_record.reload.migrated_to).to be_nil
  end
end
