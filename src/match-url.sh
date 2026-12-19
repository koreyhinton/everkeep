#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Server JoinBy Code Url

cat << EOF

    // where to ask sharecmd's server for a match
    let ${v}query = match ${!join_by} {
        JoinBy::Quick => String::new(),
        JoinBy::Private => "?private=1".to_string(),
        JoinBy::Code => format!("?code={}", ${!code}),
    };
    let ${!url} = format!("{}/match{}", ${!server}.as_deref().unwrap_or(""), ${v}query);

EOF
