# How to write a Kubernetes lab

Use this format to write your own lab or ask an AI assistant to draft one. A junior who knows basic `kubectl` should be able to follow it without guessing what to run, why they're running it, or whether the result is right. [Lab 1](lab-1/README.md) is a worked example.

## Files and setup

- Put the week overview in `week-N/README.md`. Explain the week's goal in plain English, link the labs in order, and put shared prerequisites and commands under **Setup**. Put **How to read diagram** in its own section near the top, before Setup.
- Give each lab its own folder, such as `week-N/lab-1/`. Put the handout in `README.md` and keep its manifests and other assets beside it. Link to the next lab. Say which directory to run commands from if the lab uses relative paths.
- Put manifests in `.yaml` files and use `kubectl apply -f <file>`. Don't embed YAML in shell heredocs. Supply or name the image the student will actually use; don't make them write an app, build an image, or hunt for a fixture that's missing from the handout.
- Use public images with a pinned tag, never `latest`: `registry.k8s.io/e2e-test-images/agnhost:<version>` for HTTP behavior you want to trace, official Docker Hub images such as `busybox`, `nginx` or `postgres` for the rest. If no image does what the lab needs, configure a stock one with a ConfigMap or arguments, as [Lab 3](lab-3/README.md) does with nginx.
- Use `k8s-lab` as the namespace across weeks. Reuse the namespace name and setup convention, not last week's application state. Each week's **Setup** starts clean: delete the namespace if it exists (`kubectl delete namespace k8s-lab --ignore-not-found`), then create it. For EKS, students provision their own lab cluster with Terraform. Tell them to run `terraform destroy` from the same Terraform directory when they're done and review the plan before approving. Don't add a generic **Finish** section or require students to save evidence by default.
- Labs in a week share one running state: don't clean up at the end of a lab, so the next one starts where it ended. Delete inside the steps only what the lab itself made as a throwaway, such as a temporary Service, and say why.
- One shared Terraform setup in `terraform/` builds the cluster for every week. When a week needs more than the base cluster (an ingress controller, a storage driver, Pod Identity), add it to the shared module behind a variable that is off by default, such as `enable_ebs_csi`, and tell students in that week's **Setup** to turn it on and apply. Make the install a lab step only when installing it is the lesson.
- Keep a lab to 20–30 minutes and at most about ten numbered steps. If it grows past that, it probably teaches two things: split it.

## Write the lab

1. **Start with one thing worth learning.** Name the concept and what the student will be able to explain afterward. Split a lab if it introduces two unrelated problems. Labs in the same week can build on each other; say exactly what you expect to be running at the start.
2. **Explain the situation before the commands.** Say who is calling what, what already works, and what needs to change. Use short paragraphs, each with one job. Introduce a name like *EndpointSlice* where it becomes useful. Don't make a junior unpack several new ideas in one sentence.
3. **Include a `Real-world example` section.** Give a plausible situation a team would run into. Show what goes wrong and why the team cares. Then make it clear which part the student will reproduce with the small lab fixture.
4. **Let students see the mistake.** Include the tempting shortcut, wrong setting, or assumption in the numbered steps. Say when a failure is intentional and what they should see. Change one thing, then repeat the same check where possible. The lesson is the difference they can observe, not the fact that a command ran.
5. **Number every action.** Put a short explanation above each command: what it acts on, why it's needed now, and what matters in the result. Keep one command per copyable shell block. Keep its continuation lines together; put explanations outside the block. Explain unfamiliar tools, images, and flags when they first matter.
6. **End with `Check your result`.** Name the response, field, or event that proves the change worked. If it doesn't match, give one useful place to look. Add one short question that asks the student to explain what happened or apply the idea to a slightly different case. Link to the relevant section of the official Kubernetes or AWS docs. The links are follow-up reading; the lab should be runnable without reading them first.

## Lab skeleton

Use these sections in this order. Section headings other than the fixed ones should describe the content (`## Why a working Pod IP isn't enough`), not repeat the label.

```text
# Lab N · <imperative goal, under ~60 characters>      e.g. "Give callers a stable backend address"
[Week N overview](../README.md)
## <the problem>                one or two short sections: situation, concept, the new name
## Real-world example
## What you'll compare          what the student does first, what they change, what to compare
## Before Lab N                 diagram; for an observe-only lab one "State throughout Lab N" diagram instead
## After Lab N                  diagram
## <step group>                 numbered steps, split into groups by phase (try it, change it, retry)
## Check your result            bullets, "Explain it back:" question, "Official docs:" links
[Next: Lab N+1](../lab-N+1/README.md)
```

Number steps continuously across the step groups. The last lab of a week has no next link; it ends with the reminder to destroy the cluster, as [Lab 6](lab-6/README.md) does.

## Draw the change in Mermaid

- Label two separate diagrams **Before** and **After** when a lab changes the cluster. If the lab only observes or sends requests, show one diagram labeled as the state throughout the lab. Don't use an unlabeled diagram of the end result where the reader expects their starting point.
- Keep the overall layout top to bottom. Use the same boundaries as the [diagram key](README.md#how-to-read-diagram): AWS Cloud, EKS cluster, AWS-managed control plane, data plane in the lab VPC, EC2 workers, and Pods inside the workers. Show `kubectl` outside AWS when it's relevant. Show the Service address in the data path; don't draw application requests passing through the API server.
- A week whose topic isn't the inside of the cluster (Terraform, GitHub Actions, IAM) defines its own key in its **How to read diagram** section, with the boundaries that matter there, such as GitHub, the runner, AWS and the state bucket. Keep the meaning of green, red, solid and dashed from the rules below, and reuse the amber, blue and violet boundaries wherever AWS, EKS or its control plane appear.
- In multi-worker examples, show **worker 1, worker 2, …, worker N** left to right inside the data plane. Skip intermediate workers. Label illustrative Pod placement as such, and distinguish “no lab Pods shown” from “the node is empty.” A namespace can span workers; don't draw it as a node or network boundary.
- Keep the colors consistent: amber for AWS, blue for EKS, violet for the control plane, teal for the data plane, and slate for workers. Use green for the resource that changes and red for a blocked connection. Solid arrows show requests; dashed arrows show configuration, management, or a blocked path. Label the arrows so the reader doesn't have to infer their meaning from color.

## If the week has interview questions or a 1:1

Use five scenario questions per week. Describe a symptom, a requirement, or a decision without naming the resource that solves it. Ask what the student would inspect and what result would support their answer. Give them a lab where they can observe the relevant behavior.

A 1:1 comes **after** the labs it assesses. Week 2 checks Week 1; Week 4 checks Week 3. Use an unfamiliar variation of a practised problem and ask for a diagnosis, a small fix, and a repeatable check. Don't require content from the current week before the call.

Put the questions in `week-N/questions.md` and the 1:1 task in the assessing week's `one-to-one.md`, so Week 1's task is in `week-2/one-to-one.md`. This repo is public: keep model answers, expected observations and scoring out of it, in the mentors' own notes. Score each question 0, ½ or 1: nothing relevant, a broadly right answer, or a right answer that also holds up to a follow-up question.

## Ask an assistant to draft a lab

Give it this file, the week overview, and one completed lab. Tell it the topic, what is already running, and what the learner should be able to explain. You can use this prompt:

> Write one junior-friendly Kubernetes lab using `FORMAT.md`. Start from the setup I gave you. Include a real-world example and make the student try a plausible mistake, diagnose it from something they can observe, then fix it and repeat the check. Put each command in its own copyable block and any YAML in files beside the handout. Don't invent prerequisites or claim you ran anything you didn't run.

If you're following a lab and get stuck, give your assistant the guide, the step number, and **just the command** you don't understand. Ask what each part does, why it belongs at that step, and what to expect. Ask it to explain without running the command or solving the rest of the lab.

## Before sharing

- Check the links and copy the commands as rendered.
- Render every Mermaid diagram, for example on GitHub or with `mmdc`.
- Check the files offline: `kubeconform` for manifests, `terraform fmt -check` and `terraform validate` for Terraform.
- Run the lab on a fresh cluster from its documented starting point, and the week from its **Setup**.
- Say in the commit message or pull request what you actually did. "Ran on EKS" and "syntax-checked only" are different claims; syntax checks don't prove the lab works on EKS.
