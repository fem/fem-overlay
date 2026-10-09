# Copyright 1999-2026 Gentoo Foundation
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit acct-user

DESCRIPTION="Checkmk agent system user"
ACCT_USER_ID=-1
ACCT_USER_GROUPS=( "cmk-agent" )
ACCT_USER_HOME="/var/lib/cmk-agent"
ACCT_USER_SHELL="/sbin/nologin"

acct-user_add_deps
