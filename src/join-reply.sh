#!/bin/bash

v=$1
# maps
. ${NSMAP}/bind ${v} Body JoinBy Joined Message WrongCode

cat << EOF

    // the server's reply to POST /match (Body: Result<String, String>, from
    // orc ws post-poll.sh): the match joined, or a message to show. WrongCode
    // says the message is about the code, so another can be tried.
    let mut ${!joined}: Option<MatchResp> = None;
    let mut ${!message} = String::new();
    let mut ${!wrong_code} = false;
    match &${!body} {
        Ok(${v}text) => match serde_json::from_str::<MatchResp>(${v}text) {
            Err(${v}e) => ${!message} = format!("Couldn't join a match: bad reply from the server: {}", ${v}e),
            // a server from before join codes pairs any request with whoever
            // is waiting, and replies without a code
            Ok(${v}resp) if ${!join_by} != JoinBy::Quick && ${v}resp.code.is_empty() => {
                ${!message} = "This server can't start a match with a friend: it needs updating.".to_string();
            }
            Ok(${v}resp) => ${!joined} = Some(${v}resp),
        },
        Err(${v}e) => {
            // "server replied HTTP/1.1 404 Not Found" on desktop, and
            // "server replied HTTP 404" in the browser
            let ${v}status = ${v}e.strip_prefix("server replied ").and_then(|status| status.split(' ').nth(1)).unwrap_or("");
            ${!wrong_code} = ${v}status == "404" && ${!join_by} == JoinBy::Code;
            ${!message} = if ${!wrong_code} {
                "No match is waiting with that code".to_string()
            } else if ${v}status == "503" {
                "The server is full. Try again in a few minutes.".to_string()
            } else {
                format!("Couldn't join a match: {}", ${v}e)
            };
        }
    }

EOF
