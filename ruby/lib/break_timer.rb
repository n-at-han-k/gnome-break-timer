# frozen_string_literal: true

# Break Timer - A GNOME application to remind users to take breaks
#
# Copyright 2020-2021 Dylan McCall <dylan@dylanmccall.ca>
# Ruby port Copyright 2024
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# SPDX-License-Identifier: GPL-3.0-or-later

require_relative 'break_timer/version'
require_relative 'break_timer/config'
require_relative 'break_timer/common'
require_relative 'break_timer/daemon'
require_relative 'break_timer/settings'

module BreakTimer
  class Error < StandardError; end
end
