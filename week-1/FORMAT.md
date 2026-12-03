# How to write a Kubernetes lab

Use this format to write your own lab or ask an AI assistant to draft one. A junior who knows basic `kubectl` should be able to follow it without guessing what to run, why they're running it, or whether the result is right. [Lab 1](lab-1/README.md) is a worked example.

## Files and setup

- Put the week overview in `week-N/README.md`. Explain the week's goal in plain English, link the labs in order, and put shared prerequisites and commands under **Setup**. Put **How to read diagram** in its own section near the top, before Setup.
- Give each lab its own folder, such as `week-N/lab-1/`. Put the handout in `README.md` and keep its manifests and other assets beside it. Link to the next lab. Say which directory to run commands from if the lab uses relative paths.
- Put manifests in `.yaml` files and use `kubectl apply -f <file>`. Don't embed YAML in shell heredocs. Supply or name the image the student will actually use; don't make them write an app, build an image, or hunt for a fixture that's missing from the handout.
- Use `k8s-lab` as the namespace across weeks. Reuse the namespace name and setup convention, not last week's application state. For EKS, students provision their own lab cluster with Terraform. Tell them to run `terraform destroy` from the same Terraform directory when they're done and review the plan before approving. Don't add a generic **Finish** section or require students to save evidence by default.

## Write the lab

1. **Start with one thing worth learning.** Name the concept and what the student will be able to explain afterward. Split a lab if it introduces two unrelated problems. Labs in the same week can build on each other; say exactly what you expect to be running at the start.
2. **Explain the situation before the commands.** Say who is calling what, what already works, and what needs to change. Use short paragraphs, each with one job. Introduce a name like *EndpointSlice* where it becomes useful. Don't make a junior unpack several new ideas in one sentence.
3. **Include a `Real-world example` section.** Give a plausible situation a team would run into. Show what goes wrong and why the team cares. Then make it clear which part the student will reproduce with the small lab fixture.
4. **Let students see the mistake.** Include the tempting shortcut, wrong setting, or assumption in the numbered steps. Say when a failure is intentional and what they should see. Change one thing, then repeat the same check where possible. The lesson is the difference they can observe, not the fact that a command ran.
5. **Number every action.** Put a short explanation above each command: what it acts on, why it's needed now, and what matters in the result. Keep one command per copyable shell block. Keep its continuation lines together; put explanations outside the block. Explain unfamiliar tools, images, and flags when they first matter.
6. **End with `Check your result`.** Name the response, field, or event that proves the change worked. If it doesn't match, give one useful place to look. Add one short question that asks the student to explain what happened or apply the idea to a slightly different case. Link to the relevant section of the official Kubernetes or AWS docs. The links are follow-up reading; the lab should be runnable without reading them first.

## Draw the change in Mermaid

- Label two separate diagrams **Before** and **After** when a lab changes the cluster. If the lab only observes or sends requests, show one diagram labeled as the state throughout the lab. Don't use an unlabeled diagram of the end result where the reader expects their starting point.
- Keep the overall layout top to bottom. Use the same boundaries as the [diagram key](README.md#how-to-read-diagram): AWS Cloud, EKS cluster, AWS-managed control plane, data plane in the lab VPC, EC2 workers, and Pods inside the workers. Show `kubectl` outside AWS when it's relevant. Show the Service address in the data path; don't draw application requests passing through the API server.
- In multi-worker examples, show **worker 1, worker 2, …, worker N** left to right inside the data plane. Skip intermediate workers. Label illustrative Pod placement as such, and distinguish “no lab Pods shown” from “the node is empty.” A namespace can span workers; don't draw it as a node or network boundary.
- Keep the colors consistent: amber for AWS, blue for EKS, violet for the control plane, teal for the data plane, and slate for workers. Use green for the resource that changes and red for a blocked connection. Solid arrows show requests; dashed arrows show configuration, management, or a blocked path. Label the arrows so the reader doesn't have to infer their meaning from color.

## If the week has interview questions or a 1:1

Use five scenario questions per week. Describe a symptom, a requirement, or a decision without naming the resource that solves it. Ask what the student would inspect and what result would support their answer. Give them a lab where they can observe the relevant behavior.

A 1:1 comes **after** the labs it assesses. Week 2 checks Week 1; Week 4 checks Week 3. Use an unfamiliar variation of a practised problem and ask for a diagnosis, a small fix, and a repeatable check. Don't require content from the current week before the call.

## Ask an assistant to draft a lab

Give it this file, the week overview, and one completed lab. Tell it the topic, what is already running, and what the learner should be able to explain. You can use this prompt:

> Write one junior-friendly Kubernetes lab using `FORMAT.md`. Start from the setup I gave you. Include a real-world example and make the student try a plausible mistake, diagnose it from something they can observe, then fix it and repeat the check. Put each command in its own copyable block and any YAML in files beside the handout. Don't invent prerequisites or claim you ran anything you didn't run.

If you're following a lab and get stuck, give your assistant the guide, the step number, and **just the command** you don't understand. Ask what each part does, why it belongs at that step, and what to expect. Ask it to explain without running the command or solving the rest of the lab.

Before sharing a lab, check the links, copy the commands as rendered, and render the Mermaid diagrams. Run the lab from its documented starting point if you can. If you only checked syntax, say so; that doesn't prove the lab works on EKS.
