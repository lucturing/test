# We have miser accounts closing with funds the users have given us authorization to
# move to the fbo account. We need to do so to get things to closing quickly, this code
# is for that purpose

# get the updated list of account ids that need money moved from
# https://docs.google.com/spreadsheets/d/14kD3ozRWB8p0yY6ewvZLvUFGCAPgOU46RDIILwuCx5E/edit#gid=1922203348
# account_ids = %w[82 205 364 721 50 721 833]

# copy and paste this block in console and execute

#### START ####
# xfers = []

# account_ids.map do |id|
#   a = Account.find(id)
#   next unless a.migrated_to
#   xfer =
#     Transfer.create(
#       from: a,
#       to: a.migrated_to,
#       amount_in_cents: a.last_available_balance,
#       creator: a.users.first,
#       process_on: Date.today
#     )

#   # by default, the processor stops transfers from processing for accounts that are closed
#   # or are in close_pending. notice the argument in the .process command, this overrides the
#   # close pending restriction
#   Transfers::Processor
#     .new(transfer: xfer)
#     .process(skip_pending_closure_check: true)
#   xfers << xfer
# end
# nil
#### END ####

# After running and processing transfers, verify that they _all_ were delivered
# to TP

# xfers.select { |x| x.tp_id.nil? }
# puts xfers.map {|x| "#{x.account_id}, 12/8, $#{x.amount_in_cents / 100.0}, ,https://jarvis.askzeta.com/users/show?id=#{x.creator_id}" }
# If any have not, find out why, and ensure they get to TP

# Update the rows in the sheet with the date the xfer was processed on so we know which are completed
# and which are not. Failure to do so could result in returned transfers and issues.
